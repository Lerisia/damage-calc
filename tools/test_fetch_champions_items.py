"""tools/fetch_champions_items.py — ROM roster ∪ manual additions."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fetch_champions_items as f  # noqa: E402


class BuildRoster(unittest.TestCase):
    ours = [
        {"name": "leftovers", "nameEn": "Leftovers"},
        {"name": "kings-rock", "nameEn": "King's Rock"},
        {"name": "choice-band", "nameEn": "Choice Band"},
    ]

    def test_rom_names_match_by_english_name(self):
        matched, unmatched = f.build_roster({1: "Leftovers", 2: "King’s Rock", 3: "Nope"}, self.ours, frozenset())
        self.assertEqual(matched, {"leftovers", "kings-rock"})
        self.assertEqual(unmatched, ["3\tNope"])

    def test_manual_additions_are_unioned(self):
        matched, _ = f.build_roster({1: "Leftovers"}, self.ours, frozenset({"choice-band"}))
        self.assertEqual(matched, {"leftovers", "choice-band"})

    def test_v130_manual_list_present(self):
        for k in ("choice-band", "choice-specs", "assault-vest", "weakness-policy",
                  "toxic-orb", "flame-orb", "mirror-herb", "adrenaline-orb",
                  "latiasite", "latiosite", "heatranite", "tatsugirinite"):
            self.assertIn(k, f.MANUAL_ADDITIONS)


if __name__ == "__main__":
    unittest.main()
