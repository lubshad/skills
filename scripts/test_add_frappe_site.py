"""Exercise the remote health check without SSH or provisioning a site."""

from http.server import BaseHTTPRequestHandler, HTTPServer
import os
from pathlib import Path
import subprocess
import sys
from threading import Thread
import unittest


SCRIPT = Path(__file__).with_name("add_frappe_site.sh")
PONG = (200, {"Content-Type": "application/json"}, b'{"message":"pong"}')


class CertificateCheckTest(unittest.TestCase):
    def test_root_only_files_and_missing_files(self):
        script = SCRIPT.read_text()
        start = script.rindex("  run_root systemctl reload nginx\n")
        check = script[start:script.index("  verify_site_ping HTTPS", start)]
        for missing in ("", "fullchain.pem", "privkey.pem"):
            with self.subTest(missing=missing):
                result = subprocess.run(
                    ["bash", "-euo", "pipefail", "-c", r'''
SITE=cert.example.test
missing=$1
run_root() {
  if [[ "$*" == "systemctl reload nginx" ]]; then return 0; fi
  [[ "$1" == test && "$2" == -f && "$3" == /etc/letsencrypt/live/$SITE/* &&
     "${3##*/}" != "$missing" ]]
}
''' + check, "bash", missing],
                    capture_output=True, text=True, timeout=5,
                )
                self.assertEqual(result.returncode, 1 if missing else 0, result.stderr)
                if missing:
                    self.assertIn(missing, result.stderr)


class SitePingTest(unittest.TestCase):
    def run_ping(self, *responses, proxy=None):
        script = SCRIPT.read_text()
        check = script[script.index("verify_site_ping()"):script.index("\ncommand -v sudo")]
        requests = []

        class Handler(BaseHTTPRequestHandler):
            def do_GET(self):
                status, headers, body = responses[min(len(requests), len(responses) - 1)]
                requests.append(self.path)
                self.send_response(status)
                for name, value in headers.items():
                    self.send_header(name, value)
                self.end_headers()
                self.wfile.write(body)

            def log_message(self, *_args):
                pass

        env = {**os.environ, "no_proxy": "*", "TEST_PYTHON": sys.executable}
        if proxy:
            env.update(http_proxy=proxy, no_proxy="", NO_PROXY="")

        with HTTPServer(("127.0.0.1", 0), Handler) as server:
            thread = Thread(target=server.serve_forever)
            thread.start()
            try:
                result = subprocess.run(
                    ["bash", "-euo", "pipefail", "-c", check + r'''
SITE=ping.example.test
BENCH_DIR=/unused
run_as_bench() { shift; "$TEST_PYTHON" "$@"; }
sleep() { :; }
verify_site_ping HTTP -H "Host: $SITE" "$1"
''', "bash", f"http://127.0.0.1:{server.server_port}/api/method/frappe.ping"],
                    capture_output=True, text=True, env=env, timeout=10,
                )
            finally:
                server.shutdown()
                thread.join()

        return result, requests

    def test_retries_empty_response_then_accepts_pong(self):
        result, requests = self.run_ping((200, {}, b""), PONG)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(requests), 2)
        self.assertIn("Frappe ping verified", result.stdout)

    def test_reports_persistent_redirect_without_following_it(self):
        result, requests = self.run_ping(
            (302, {"Content-Type": "text/html", "Location": "/login"}, PONG[2])
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(requests, ["/api/method/frappe.ping"] * 4)
        self.assertIn("status=302", result.stderr)
        self.assertIn("content-type=text/html", result.stderr)
        self.assertIn("/login", result.stderr)
        self.assertNotIn("Traceback", result.stderr)

    def test_rejects_valid_json_that_is_not_a_pong(self):
        result, requests = self.run_ping((200, {"Content-Type": "application/json"}, b"[]"))
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(len(requests), 4)
        self.assertIn("expected HTTP 200 with message=pong", result.stderr)
        self.assertNotIn("Traceback", result.stderr)

    def test_ignores_proxy_environment_on_loopback(self):
        result, requests = self.run_ping(PONG, proxy="http://127.0.0.1:1")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(requests), 1)
