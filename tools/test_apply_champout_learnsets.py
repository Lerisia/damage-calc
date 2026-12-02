"""Name mapping of tools/apply_champout_learnsets.py (champout species
string → our Showdown-style learnset key)."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import apply_champout_learnsets as a  # noqa: E402


class ToShowdownKey(unittest.TestCase):
    def test_plain_and_suffixed(self):
        self.assertEqual(a.to_showdown_key("Greninja"), "greninja")
        self.assertEqual(a.to_showdown_key("Rotom-Wash"), "rotomwash")
        self.assertEqual(a.to_showdown_key("Urshifu-Rapid-Strike"), "urshifurapidstrike")

    def test_mega_skipped(self):
        self.assertIsNone(a.to_showdown_key("Greninja-Mega"))

    def test_greninja_battle_bond(self):
        # champout writes multi-word PKHeX form names after a dash
        # ("Tauros-Paldea Combat"); Showdown's key is greninjabond.
        self.assertEqual(a.to_showdown_key("Greninja-Battle Bond"), "greninjabond")
        self.assertEqual(a.to_showdown_key("Greninja-Bond"), "greninjabond")
        self.assertEqual(a.to_showdown_key("Greninja-Ash"), "greninjabond")


if __name__ == "__main__":
    unittest.main()
