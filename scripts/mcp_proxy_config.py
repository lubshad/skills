"""Install MCP routes in the frontend host's active Nginx configuration over SSH."""

import argparse
import difflib
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import sys
import tempfile
from urllib.parse import urlsplit


class ArgumentParser(argparse.ArgumentParser):
    def error(self, message):
        self.print_help(sys.stderr)
        self.exit(2, f'{self.prog}: error: {message}\n')


def origin(value):
    if not re.fullmatch(r'(?:https://)?[A-Za-z0-9.-]+(?::[0-9]+)?/?', value):
        raise argparse.ArgumentTypeError('expected a domain or an HTTPS origin without a path')
    if not value.startswith('https://'):
        value = 'https://' + value
    try:
        port = urlsplit(value).port
    except ValueError as exc:
        raise argparse.ArgumentTypeError('invalid port') from exc
    if port == 0:
        raise argparse.ArgumentTypeError('invalid port')
    return value.rstrip('/').lower()


# Ignore quoted braces, escaped characters and comments; keep insertion offsets.
TOKEN = re.compile(r'''\#[^\n]*|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|\$\{\w+\}|[{};]|(?:\\.|[^\s{};\#'"\\])+''')


def servers(text):
    stack, words = [], []
    for token in TOKEN.finditer(text):
        word = token.group()
        if word.startswith('#'):
            continue
        if word == '{':
            stack.append((words, token.end(), []))
            words = []
        elif word == '}':
            head, start, directives = stack.pop()
            if head == ['server']:
                yield start, directives, text[start:token.start()]
            words = []
        elif word == ';':
            if stack:
                stack[-1][2].append(words)
            words = []
        else:
            words.append(word.strip('\"\''))


def select(paths, frontend, override):
    parsed = urlsplit(frontend)
    matches = []
    for p in set(paths):
        if override and p != override.resolve():
            continue
        source = p.read_text()
        for start, directives, body in servers(source):
            names = [v.lower() for d in directives if d[:1] == ['server_name'] for v in d[1:]]
            tls = any(d[:1] == ['listen'] and len(d)>1 and 'ssl' in d[2:] and d[1].split(':')[-1] == str(parsed.port or 443) for d in directives)
            if tls and (parsed.hostname in names or override and any(n.startswith('*.') and parsed.hostname.endswith(n[1:]) for n in names)):
                matches.append((p, source, start, body))
    if len(matches) != 1:
        raise SystemExit(f'Found {len(matches)} matching HTTPS server blocks. Check the listener and server_name, or specify --site-config.')
    return matches[0]


def write(path, text):
    with tempfile.NamedTemporaryFile(mode='w', dir=path.parent, delete=False) as tmp:
        stage = Path(tmp.name)
        try:
            tmp.write(text)
            tmp.flush()
            if path.exists():
                stat = path.stat()
                os.chown(stage, stat.st_uid, stat.st_gid)
                shutil.copystat(path, stage)
            os.replace(stage, path)
        finally:
            stage.unlink(missing_ok=True)


def run_remote(args):
    script = Path(__file__).resolve()
    key = Path(args.ssh_key).expanduser()
    if not key.is_absolute() and not key.is_file():
        key = script.parent / key
    if not key.is_file():
        raise SystemExit(f'SSH key not found: {key}')

    host = args.ssh_host or urlsplit(args.frontend_origin).hostname
    remote_args = ['python3', '-', '--local', '--frontend', args.frontend_origin,
                   '--backend', args.backend_origin]
    if args.site_config is not None:
        remote_args.extend(['--site-config', str(args.site_config)])
    if args.dry_run:
        remote_args.append('--dry-run')
    command = shlex.join(remote_args)
    remote = (f'if [ "$(id -u)" -eq 0 ]; then exec {command}; '
              f'else exec sudo -n {command}; fi')

    # Stream both files so the remote host needs no checkout or staging files.
    template = script.with_name('mcp-proxy.conf.template').read_text()
    payload = (f'exec(compile({script.read_text()!r}, "mcp_proxy_config.py", "exec"))\n'
               f'main({template!r})\n')
    # The streamed source must not run its __main__ entry point before main(template).
    payload = '__name__ = "mcp_proxy_config"\n' + payload
    result = subprocess.run(
        ['ssh', '-T', '-i', str(key), '-p', args.ssh_port, '--',
         f'{args.ssh_user}@{host}', remote], input=payload, text=True)
    return result.returncode


def main(template=None):
    parser = ArgumentParser(description=__doc__)
    required = parser.add_argument_group('required arguments')
    for side in ('frontend', 'backend'):
        required.add_argument('--'+side, '--'+side+'-origin', dest=side+'_origin',
                              type=origin, required=True,
                              help='domain (defaults to HTTPS) or full HTTPS origin')
    parser.add_argument('--ssh-user', default=os.environ.get('SSH_USER', 'root'),
                        help='SSH user (default: root; other users need passwordless sudo)')
    parser.add_argument('--ssh-host', default=os.environ.get('SSH_HOST'),
                        help='SSH destination (default: frontend hostname)')
    parser.add_argument('--ssh-key', default=os.environ.get('SSH_KEY', 'personal'),
                        help='SSH private key (default: personal)')
    parser.add_argument('--ssh-port', default=os.environ.get('SSH_PORT', '22'),
                        help='SSH port (default: 22)')
    parser.add_argument('--local', action='store_true', help='run on this host instead of using SSH')
    parser.add_argument('--site-config', type=Path, help='restrict selection to this active file on the target host')
    parser.add_argument('--dry-run', action='store_true', help='show diff without writing or reloading')
    args = parser.parse_args()
    if not args.local:
        return run_remote(args)
    try:
        dump = subprocess.check_output(['nginx', '-T'], text=True)
    except subprocess.CalledProcessError as exc:
        raise SystemExit('nginx -T failed; no changes made. Check the errors above.') from exc
    paths = [Path(p).resolve() for p in re.findall(r'^# configuration file (/.+):$', dump, re.M)]
    site, before, pos, body = select(paths, args.frontend_origin, args.site_config)
    directory = Path('/etc/nginx/mcp-proxy')
    snippet = directory / (urlsplit(args.frontend_origin).netloc + '.inc')
    marker = '# Managed by add_mcp_proxy.sh\n'
    if template is None:
        template = Path(__file__).with_name('mcp-proxy.conf.template').read_text()
    rendered = marker + template.replace('${FRONTEND_ORIGIN}',args.frontend_origin).replace('${BACKEND_ORIGIN}',args.backend_origin)
    include = f'include {snippet};'
    after = before if re.search(r'(?m)^\s*'+re.escape(include)+r'\s*$',body) else before[:pos]+'\n    '+include+'\n'+before[pos:]
    routes = re.findall(r'^location = (\S+)', rendered, re.M)
    if any(re.search(r'\blocation\s+(?:[=^~]+\s+)?[\"\']?'+re.escape(route)+r'[\"\']?\s*\{',body) for route in routes):
        raise SystemExit('Conflicting MCP location already present; no changes made.')
    old = snippet.read_text() if snippet.exists() else ''
    if snippet.is_symlink() or snippet.exists() and not old.startswith(marker):
        raise SystemExit('Refusing to replace unmanaged snippet')
    print(f'Frontend site: {site}')
    changes = [(p,a,b) for p,a,b in [(snippet,old,rendered),(site,before,after)] if a!=b]
    for p,a,b in changes:
        print(''.join(difflib.unified_diff(a.splitlines(True),b.splitlines(True),str(p),str(p),n=1)),end='')
    if not changes:
        print('Already configured.')
    if args.dry_run or not changes:
        return
    directory.mkdir(exist_ok=True)
    backup = Path(tempfile.mkdtemp(prefix='backup-',dir=directory))
    written = []
    try:
        for idx,(p,a,b) in enumerate(changes):
            if (p.read_text() if p.exists() else '') != a:
                raise RuntimeError(f'{p} changed since discovery')
            saved = backup / str(idx) if p.exists() else None
            if saved:
                shutil.copy2(p,saved)
            write(p,b)
            written.append((p,saved))
        subprocess.run(['nginx','-t'],check=True)
        subprocess.run(['systemctl','reload','nginx'],check=True)
    except BaseException:
        for p,saved in reversed(written):
            if saved:
                write(p,saved.read_text())
            else:
                p.unlink()
        raise
    print(f'Validated and reloaded. Backups: {backup}')


if __name__ == '__main__':
    raise SystemExit(main())
