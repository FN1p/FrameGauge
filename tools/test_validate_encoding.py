"""Source gate reads UTF-8 even on a legacy Windows ACP; real Cyrillic still fails."""
import contextlib
import io
import pathlib
import runpy
import sys
import unittest
from unittest.mock import patch

class ValidateEncodingTest(unittest.TestCase):
    def run_validator(self, inject=False):
        checker = pathlib.Path(__file__).with_name("validate.py")
        native = pathlib.Path.read_text
        def legacy_read(path, encoding=None, *args, **kwargs):
            s = native(path, encoding or "cp1251", *args, **kwargs)
            if inject and path.name == "runtime.gd" and path.parent.name == "pft_benchmark":
                s += "\n# \u041f\u0440\u0438\u0432\u0435\u0442\n"
            return s
        with patch.object(pathlib.Path, "read_text", legacy_read), patch.object(sys, "argv", [str(checker)]):
            runpy.run_path(str(checker), run_name="__main__")

    def test_cp1251_default_does_not_invent_cyrillic(self):
        self.run_validator()

    def test_real_cyrillic_is_not_silenced(self):
        output = io.StringIO()
        with contextlib.redirect_stdout(output), self.assertRaises(SystemExit) as ex:
            self.run_validator(inject=True)
        self.assertEqual(ex.exception.code, 1)
        self.assertIn("Cyrillic in addon source", output.getvalue())

if __name__ == "__main__":
    unittest.main()
