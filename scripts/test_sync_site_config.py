"""Isolated checks; never contact a server or restore a real site."""

import base64
import gzip
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


HELPER = Path(__file__).with_name("sync_site_config.py")
SCRIPT = Path(__file__).with_name("sync_server_data.sh")
spec = importlib.util.spec_from_file_location("sync_site_config", HELPER)
config = importlib.util.module_from_spec(spec)
spec.loader.exec_module(config)
KEY = base64.urlsafe_b64encode(b"x" * 32).decode()


class ConfigSyncTests(unittest.TestCase):
	def test_allowlist_and_protection(self) -> None:
		remote = {"encryption_key": KEY, "custom_token": "secret", "db_password": "production"}
		self.assertEqual(config.selected_config(remote, []), {"encryption_key": KEY})
		self.assertEqual(config.selected_config(remote, ["custom_token"])["custom_token"], "secret")
		for key in ["db_password", "redis_cache", "host_name", "developer_mode", "pause_scheduler"]:
			with self.assertRaises(ValueError):
				config.selected_config({**remote, key: "production"}, [key])
		for remote in [{}, {"encryption_key": "invalid"}, {"encryption_key": None}]:
			with self.assertRaises(ValueError):
				config.selected_config(remote, [])

	def test_backup_and_atomic_merge(self) -> None:
		with tempfile.TemporaryDirectory() as directory:
			root = Path(directory)
			remote = root / "remote.json"
			local = root / "site_config.json"
			remote.write_text(json.dumps({"encryption_key": KEY, "custom_token": "secret", "db_name": "production"}))
			original = {"db_name": "local", "db_password": "local-password", "developer_mode": 1}
			local.write_text(json.dumps(original))
			args = ["--remote", str(remote), "--local", str(local), "--key", "custom_token"]
			for action in ["validate", "backup", "apply"]:
				result = subprocess.run(["python3", str(HELPER), action, *args], capture_output=True, text=True)
				self.assertEqual(result.returncode, 0, result.stderr)
				self.assertNotIn("secret", result.stdout)
			self.assertEqual(json.loads(local.read_text()), {**original, "encryption_key": KEY, "custom_token": "secret"})
			backup = next(root.glob("site_config.pre-sync-*.json"))
			self.assertEqual(json.loads(backup.read_text()), original)
			for path in [local, backup]:
				self.assertEqual(path.stat().st_mode & 0o777, 0o600)

	def test_invalid_and_new_site_validation(self) -> None:
		with tempfile.TemporaryDirectory() as directory:
			root = Path(directory)
			remote = root / "remote.json"
			local = root / "missing.json"
			for content, expected in [("[1]", 1), ('{"secret": broken}', 1), (json.dumps({"encryption_key": KEY}), 0)]:
				remote.write_text(content)
				result = subprocess.run(["python3", str(HELPER), "validate", "--remote", str(remote), "--local", str(local)], capture_output=True, text=True)
				self.assertEqual(result.returncode, expected)
				self.assertFalse(local.exists())
				self.assertNotIn("broken", result.stderr)

	def test_failures_name_the_key_without_values(self) -> None:
		cases = [
			({"db_password": "local-only"}, [], "Required remote configuration key is missing: encryption_key"),
			({"encryption_key": KEY, "custom_token": "sensitive-value"}, ["custom_token", "db_password"], "Protected local configuration key cannot be synced: db_password"),
			({"encryption_key": "not-a-fernet-key"}, [], "Remote encryption_key must be a valid Fernet key"),
		]
		with tempfile.TemporaryDirectory() as directory:
			root = Path(directory)
			remote = root / "remote.json"
			local = root / "site_config.json"
			local.write_text('{"db_name": "local"}')
			for remote_config, keys, expected in cases:
				remote.write_text(json.dumps(remote_config))
				args = ["python3", str(HELPER), "validate", "--remote", str(remote), "--local", str(local)]
				for key in keys:
					args += ["--key", key]
				result = subprocess.run(args, capture_output=True, text=True)
				self.assertEqual(result.returncode, 1, result.stderr)
				self.assertIn("Configuration sync failed:", result.stderr)
				self.assertIn(expected, result.stderr)
				self.assertNotIn("sensitive-value", result.stderr)
				self.assertNotIn(KEY, result.stderr)

	def test_dry_run_has_no_side_effects(self) -> None:
		with tempfile.TemporaryDirectory() as directory:
			root = Path(directory)
			key = root / "key"
			key.touch()
			result = subprocess.run(["bash", str(SCRIPT), "--remote-site", "example.test", "--local-site", "local.test", "--local-bench", directory, "--ssh-key", str(key), "--mariadb-root-username", "root", "--mariadb-root-password", "fixture"], capture_output=True, text=True)
			self.assertEqual(result.returncode, 0, result.stderr)
			self.assertIn("configuration paired with the database", result.stdout)
			self.assertEqual(list(root.iterdir()), [key])

	def test_mocked_restore_sequence(self) -> None:
		for mode in ["new-site", "database-only", "with-files", "missing-archive", "failed-migrate"]:
			with self.subTest(mode=mode), tempfile.TemporaryDirectory() as directory:
				root = Path(directory)
				bin_dir = root / "bin"
				bin_dir.mkdir()
				(root / "key").touch()
				local = root / "sites/local.test/site_config.json"
				(root / "sites").mkdir()
				uploads = local.parent / "public/files"
				if mode != "new-site":
					local.parent.mkdir(parents=True)
					local.write_text('{"db_name":"local"}')
					uploads.mkdir(parents=True)
					(uploads / "local.txt").write_text("keep unless syncing files")
				remote = root / "remote/sites/example.test"
				backups = remote / "private/backups"
				backups.mkdir(parents=True)
				prefix = "20260101_060000-example_test-"
				(backups / f"{prefix}database.sql.gz").write_bytes(gzip.compress(b"fixture"))
				(backups / f"{prefix}site_config_backup.json").write_text(
					json.dumps({"encryption_key": KEY, "db_name": "production"})
				)
				(backups / "20260101_120000-example_test-database.sql.gz").touch()
				(backups / "20260101_180000-example_test-database.sql.gz").write_bytes(gzip.compress(b"unpaired"))
				for folder in ["public", "private"]:
					files = remote / folder / "files"
					files.mkdir(parents=True)
					(files / "remote.txt").write_text(folder)
				commands = {
					"pgrep": "exit 0",
					"ssh": '''command="${@: -1}"
bash -c "${command/bash -lc /bash -c }"''',
					"scp": '''source="${@: -2:1}"
destination="${@: -1}"
cp -- "${source#*:}" "$destination"''',
					"bench": '''printf '%s\\n' "$*" >> "$MOCK_ROOT/events"
if [[ "$*" == *get_backup_path ]]; then
  printf './%s/private/backups\\n' "$2"
fi
if [[ "$3" == backup ]]; then
  shift 4
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --backup-path-db) cp sites/example.test/private/backups/20260101_060000-example_test-database.sql.gz "$2";;
      --backup-path-conf) cp sites/example.test/private/backups/20260101_060000-example_test-site_config_backup.json "$2";;
      --backup-path-files) tar -cf "$2" -C sites ./example.test/public/files;;
      --backup-path-private-files)
        if [[ "$MODE" != missing-archive ]]; then
          tar -cf "$2" -C sites ./example.test/private/files
        fi;;
    esac
    shift 2
  done
fi
if [[ "$1" == new-site ]]; then
  mkdir -p "$MOCK_ROOT/sites/local.test"
  printf '{"db_name":"local"}' > "$MOCK_ROOT/sites/local.test/site_config.json"
fi
if [[ "$*" == *restore* ]]; then
  compgen -G "$MOCK_ROOT/sites/local.test/site_config.pre-sync-*.json" >/dev/null || exit 9
fi
if [[ "$*" == *migrate* ]]; then
  python3 -c 'import json,os; assert json.load(open(os.environ["MOCK_ROOT"]+"/sites/local.test/site_config.json"))["encryption_key"]'
  [[ "$MODE" != failed-migrate ]] || exit 3
fi''',
				}
				for name, body in commands.items():
					path = bin_dir / name
					path.write_text("#!/usr/bin/env bash\nset -e\n" + body + "\n")
					path.chmod(0o700)
				env = {**os.environ, "PATH": f"{bin_dir}:{os.environ['PATH']}", "MOCK_ROOT": directory, "MODE": mode}
				options = ["--with-files"] if mode in {"with-files", "missing-archive"} else []
				result = subprocess.run(["bash", str(SCRIPT), "--execute", *options, "--remote-site", "example.test", "--remote-bench", str(root / "remote"), "--local-site", "local.test", "--local-bench", directory, "--ssh-key", str(root / "key"), "--mariadb-root-username", "root", "--mariadb-root-password", "fixture"], env=env, capture_output=True, text=True)
				events = (root / "events").read_text()
				if mode in {"missing-archive", "failed-migrate"}:
					self.assertNotEqual(result.returncode, 0)
					self.assertNotIn("delete_temp_backups", events)
					if mode == "missing-archive":
						self.assertNotIn(" restore ", events)
						self.assertTrue((uploads / "local.txt").is_file())
					continue
				self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
				self.assertEqual(json.loads(local.read_text()), {"db_name": "local", "encryption_key": KEY})
				self.assertTrue(events.endswith("--site local.test execute frappe.utils.backups.delete_temp_backups\n"))
				saved = local.parent / "private/backups"
				if mode == "with-files":
					self.assertEqual((uploads / "remote.txt").read_text(), "public")
					self.assertEqual((local.parent / "private/files/remote.txt").read_text(), "private")
					self.assertFalse((uploads / "local.txt").exists())
					self.assertEqual(len(list(saved.glob("*"))), 4)
					self.assertIn(" backup --with-files ", events)
				else:
					self.assertNotIn(" backup ", events)
					self.assertEqual(sorted(p.name for p in saved.iterdir()), [
						f"{prefix}database.sql.gz", f"{prefix}site_config_backup.json",
					])
					if mode == "database-only":
						self.assertTrue((uploads / "local.txt").is_file())


if __name__ == "__main__":
	unittest.main()
