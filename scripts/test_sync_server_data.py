import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("sync_server_data.sh").resolve()


class SyncBackupTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        (self.root / "sites").mkdir()
        (self.root / "key").touch()
        self.bin = self.root / "bin"
        self.bin.mkdir()
        self.stub("ssh", 'export PATH="$TEST_BIN:$PATH"; eval "set -- ${!#}"; bash -c "$3"')
        self.stub("bench", '''
if [[ $3 == execute ]]; then echo "$PWD/backups"; exit; fi
echo "$@" >> "$PWD/calls"
exit 1''')
        self.stub("scp", 'echo "unexpected download" >&2; exit 1')
        (self.root / "backups").mkdir()

    def stub(self, name, body):
        path = self.bin / name
        path.write_text("#!/bin/bash\n" + body + "\n")
        path.chmod(0o700)

    def sync(self, *args):
        result = subprocess.run(
            [str(SCRIPT), "--remote-site", "test.example", "--local-site", "test.localhost",
             "--ssh-key", str(self.root / "key"), "--remote-bench", str(self.root),
             "--local-bench", str(self.root), "--mariadb-root-username", "test",
             "--mariadb-root-password", "test", *args],
            env=dict(os.environ, TEST_BIN=str(self.bin), PATH=f"{self.bin}:{os.environ['PATH']}"),
            capture_output=True, text=True)
        return result.returncode, result.stdout + result.stderr

    def test_missing_pair(self):
        (self.root / "backups/20261216-test_example-database.sql.gz").write_text("db")
        code, output = self.sync("--execute")
        self.assertNotEqual(code, 0)
        self.assertIn("--fresh-backup", output)
        self.assertFalse((self.root / "calls").exists())

    def test_fresh_database_only(self):
        code, output = self.sync("--execute", "--fresh-backup")
        self.assertNotEqual(code, 0)
        self.assertIn("Could not take", output)
        call = (self.root / "calls").read_text()
        self.assertIn("--backup-path-conf", call)
        self.assertNotIn("--with-files", call)

    def test_directory_survives_file_backup_cleanup(self):
        folder = self.root / "backups/vimeo"
        folder.mkdir()
        (folder / "keep").touch()
        env = self.root / "env/bin"
        env.mkdir(parents=True)
        (env / "python").symlink_to(sys.executable)
        utils = self.root / "sites/frappe/utils"
        utils.mkdir(parents=True)
        (utils.parent / "__init__.py").touch()
        (utils / "backups.py").write_text("def is_file_old(path, hours): return True\n")
        (utils / "bench_helper.py").write_text("""
import sys
from pathlib import Path
from . import backups

def main():
    root = Path.cwd().parent
    assert "--with-files" in sys.argv
    for path in (root / "backups").iterdir():
        if backups.is_file_old(path, 23):
            path.unlink()
    (root / "calls").write_text("cleanup completed")
    sys.exit(1)
""")
        old = self.root / "backups/expired.sql.gz"
        old.touch()
        code, output = self.sync("--execute", "--with-files")
        self.assertNotEqual(code, 0)
        self.assertIn("Protecting non-file", output)
        self.assertTrue((folder / "keep").exists())
        self.assertFalse(old.exists())
        self.assertEqual((self.root / "calls").read_text(), "cleanup completed")

    def test_conflict_and_dry_run(self):
        self.assertIn("cannot be combined", self.sync("--fresh-backup", "--skip-backup")[1])
        code, output = self.sync("--fresh-backup")
        self.assertEqual(code, 0)
        self.assertIn("fresh remote database", output)
        self.assertFalse((self.root / "calls").exists())


if __name__ == "__main__":
    unittest.main()