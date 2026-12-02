import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Movepool additions of the Pokémon Champions balance update of
/// 2026-12-02 (v1.3.0), verbatim from the official patch notes as
/// listed on serebii.net/pokemonchampions/patch.shtml. They are carried
/// by MANUAL_ADDITIONS in tools/apply_champout_learnsets.py until the
/// champout parse includes them.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const additions = <String, List<String>>{
    'psychup': [
      'alakazam', 'starmie', 'mrmime', 'mawile', 'altaria', 'castform',
      'absol', 'roserade', 'weavile', 'rotom', 'rotomheat', 'rotomwash',
      'rotomfrost', 'rotomfan', 'rotommow', 'liepard', 'musharna', 'audino',
      'cofagrigus', 'slurpuff', 'drampa', 'annihilape',
    ],
    'slackoff': ['emboar'],
    'roost': ['beedrill', 'hydreigon'],
    'tailwind': ['emolga'],
    'wonderroom': ['umbreon'],
    'playrough': [
      'vaporeon', 'jolteon', 'flareon', 'espeon', 'umbreon', 'leafeon',
      'glaceon',
    ],
  };

  test('v1.3.0 movepool additions are in learnsets.json', () async {
    final raw = await rootBundle.loadString('assets/learnsets.json');
    final learnsets = json.decode(raw) as Map<String, dynamic>;
    final missing = <String>[];
    additions.forEach((move, species) {
      for (final s in species) {
        final moves = (learnsets[s] as List?)?.cast<String>();
        if (moves == null || !moves.contains(move)) missing.add('$s: $move');
      }
    });
    expect(missing, isEmpty, reason: missing.join('\n'));
  });

  test('inverse_learnsets.json agrees for the new entries', () async {
    final raw = await rootBundle.loadString('assets/inverse_learnsets.json');
    final inverse = json.decode(raw) as Map<String, dynamic>;
    final missing = <String>[];
    additions.forEach((move, species) {
      final learners = (inverse[move] as List?)?.cast<String>() ?? const [];
      for (final s in species) {
        if (!learners.contains(s)) missing.add('$move ← $s');
      }
    });
    expect(missing, isEmpty, reason: missing.join('\n'));
  });
}
