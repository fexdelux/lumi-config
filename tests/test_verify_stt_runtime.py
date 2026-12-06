import importlib.util
import tempfile
import unittest
from pathlib import Path


SCRIPT = Path(__file__).resolve().parents[1] / "scripts/verify-stt-runtime.py"
SPEC = importlib.util.spec_from_file_location("verify_stt_runtime", SCRIPT)
RUNTIME = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(RUNTIME)


class SeedPreferencesTests(unittest.TestCase):
    def setUp(self):
        root = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.target = root / "stt.json"

    @staticmethod
    def write_defaults(path):
        path.write_text('{"wake_enabled": false, "wake_alias": "lume"}\n')
        path.chmod(0o600)

    def test_creates_private_defaults(self):
        RUNTIME.seed_preferences(self.target, self.write_defaults)
        self.assertIn('"wake_enabled": false', self.target.read_text())
        self.assertEqual(self.target.stat().st_mode & 0o777, 0o600)

    def test_preserves_existing_file_byte_for_byte(self):
        original = b'{ "wake_enabled": true, "wake_alias": "luna" }\n'
        self.target.write_bytes(original)
        RUNTIME.seed_preferences(self.target, self.write_defaults)
        self.assertEqual(self.target.read_bytes(), original)

    def test_concurrent_writer_is_not_overwritten(self):
        original = b'{"wake_enabled": true, "wake_alias": "luna"}\n'

        def write_racing_defaults(path):
            self.write_defaults(path)
            self.target.write_bytes(original)

        RUNTIME.seed_preferences(self.target, write_racing_defaults)
        self.assertEqual(self.target.read_bytes(), original)
