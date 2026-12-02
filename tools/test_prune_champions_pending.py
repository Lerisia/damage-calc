"""tools/prune_champions_pending.py — a pending entrant leaves the list
once BOTH usage tables rank it; a species ranked in only one format
stays (it must still show in the other format's roster)."""
import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import prune_champions_pending as prune  # noqa: E402


class Prune(unittest.TestCase):
    def test_prune(self):
        pending = {"_meta": {}, "species": ["Dondozo", "Flygon", "Mega Heatran"]}
        singles = {"_meta": {}, "Dondozo": {}, "Flygon": {}}
        doubles = {"_meta": {}, "Dondozo": {}}
        kept, dropped = prune.prune(pending, singles, doubles)
        self.assertEqual(dropped, ["Dondozo"])
        self.assertEqual(kept["species"], ["Flygon", "Mega Heatran"])

    def test_roundtrip_file(self):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / "pending.json"
            p.write_text(json.dumps({"_meta": {"x": 1}, "species": ["A", "B"]}))
            s = Path(d) / "s.json"; s.write_text(json.dumps({"A": {}}))
            t = Path(d) / "t.json"; t.write_text(json.dumps({"A": {}, "B": {}}))
            self.assertEqual(prune.run(p, s, t), ["A"])
            self.assertEqual(json.loads(p.read_text())["species"], ["B"])
            self.assertEqual(json.loads(p.read_text())["_meta"]["x"], 1)


if __name__ == "__main__":
    unittest.main()
