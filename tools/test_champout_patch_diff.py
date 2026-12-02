"""Offline checks for the champout patch diff: the dump parser and the
diff sections, on inline samples. Run: python3 tools/test_champout_patch_diff.py
"""
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import champout_patch_diff as d  # noqa: E402

DUMP_OLD = """0003 - Venusaur
80/82/83/100/100/80
Grass/Poison
Overgrow/Overgrow/Chlorophyll
Moves:
- Swords Dance
- Body Slam
0003 - Venusaur-Mega
80/100/123/122/120/80
Grass/Poison
Thick Fat/Thick Fat/Thick Fat
Moves:
- Swords Dance
0065 - Alakazam
55/50/45/135/95/120
Psychic
Synchronize/Inner Focus/Magic Guard
Moves:
- Psychic
"""

DUMP_NEW = """0003 - Venusaur
80/82/83/100/100/80
Grass/Poison
Overgrow/Overgrow/Chlorophyll
Moves:
- Swords Dance
- Psych Up
0065 - Alakazam
55/50/45/135/95/120
Psychic
Synchronize/Inner Focus/Magic Guard
Moves:
- Psychic
- Psych Up
0122 - Mr. Mime
40/45/65/100/120/90
Psychic/Fairy
Soundproof/Filter/Technician
Moves:
- Psychic
"""


class DumpParser(unittest.TestCase):
    def test_blocks(self):
        p = d.parse_dump(DUMP_OLD)
        self.assertEqual(list(p), ["0003 - Venusaur", "0003 - Venusaur-Mega",
                                   "0065 - Alakazam"])
        v = p["0003 - Venusaur"]
        self.assertEqual(v["stats"], [80, 82, 83, 100, 100, 80])
        self.assertEqual(v["types"], ["Grass", "Poison"])
        self.assertEqual(v["abilities"], ["Overgrow", "Overgrow", "Chlorophyll"])
        self.assertEqual(v["moves"], {"Swords Dance", "Body Slam"})
        self.assertEqual(p["0065 - Alakazam"]["types"], ["Psychic"])


class TypeNumbering(unittest.TestCase):
    def test_data_ids_skip_the_unused_label_slot(self):
        lab = {i: n for i, n in enumerate(
            ["Normal", "Fighting", "Flying", "Poison", "Ground", "Rock", "Bug",
             "Ghost", "Steel", "???", "Fire", "Water", "Grass", "Electric",
             "Psychic", "Ice", "Dragon", "Dark", "Fairy"])}
        d.labels = lambda sha, path, prefix: lab  # offline
        t = d.type_names("x")
        self.assertEqual((t[0], t[8], t[9], t[10], t[17]),
                         ("Normal", "Steel", "Fire", "Water", "Fairy"))
        self.assertNotIn("???", t.values())


class Sections(unittest.TestCase):
    def test_species_diff(self):
        text = "\n".join(d.diff_dump(d.parse_dump(DUMP_OLD), d.parse_dump(DUMP_NEW)))
        self.assertIn("added (1): Mr. Mime", text)
        self.assertIn("removed (1): Venusaur-Mega", text)
        self.assertIn("**Venusaur**: + Psych Up | − Body Slam", text)
        self.assertIn("**Alakazam**: + Psych Up", text)
        self.assertIn("+ **Psych Up** (2): Venusaur, Alakazam", text)

    def test_move_stats_diff(self):
        types = {5: "Rock"}
        old = {1: dict(name="Rock Slide", available=1, type=5, category=0, power=75,
                       accuracy=90, pp=10, priority=0, target=3, direct=0),
               2: dict(name="Unused", available=0, type=5, category=0, power=10,
                       accuracy=100, pp=10, priority=0, target=0, direct=0)}
        new = {1: {**old[1], "accuracy": 95},
               2: {**old[2], "power": 20}}
        text = "\n".join(d.diff_waza(old, new, types))
        self.assertIn("**Rock Slide**: accuracy 90 → 95", text)
        self.assertNotIn("Unused", text)  # never legal → ignored

    def test_legal_and_items(self):
        self.assertIn("added (1): Psych Up",
                      "\n".join(d.diff_avail({"Tackle"}, {"Tackle", "Psych Up"})))
        self.assertIn("removed (1): Choice Band",
                      "\n".join(d.diff_items({1: "Choice Band", 2: "Leftovers"},
                                             {2: "Leftovers"})))


if __name__ == "__main__":
    unittest.main()
