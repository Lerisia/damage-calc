import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:damage_calc/data/champions_usage.dart';
import 'package:damage_calc/data/pokedex.dart';

/// Day-one entrants. On a patch day the new Pokémon are playable
/// hours before any statistics site ranks them, so
/// `assets/champions_pending.json` lists them and [isInChampions]
/// honours the list in both formats until the usage tables carry the
/// species (tools/prune_champions_pending.py then drops them). The
/// list never supplies usage data — [championsUsageFor] stays null, so
/// the recommendations fall back to defaults. User decision 2026-12-02
/// ("입국 목록이 당일 바로 필요해요").
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<List<String>> pending() async {
    final raw = json.decode(
        await rootBundle.loadString('assets/champions_pending.json'));
    return (raw['species'] as List).cast<String>();
  }

  test('every pending name is a real dex entry', () async {
    final dex = (await loadPokedex()).map((p) => p.name).toSet();
    final bad = (await pending()).where((n) => !dex.contains(n)).toList();
    expect(bad, isEmpty, reason: bad.join(', '));
  });

  test('pending species count as in Champions in both formats', () async {
    await loadChampionsUsage(format: ChampionsFormat.singles);
    await loadChampionsUsage(format: ChampionsFormat.doubles);
    final names = await pending();
    expect(names, contains('Dondozo'));
    for (final n in names) {
      expect(isInChampions(n, format: ChampionsFormat.singles), isTrue, reason: n);
      expect(isInChampions(n, format: ChampionsFormat.doubles), isTrue, reason: n);
    }
    // No usage data is invented for them.
    expect(championsUsageFor('Dondozo', format: ChampionsFormat.singles), isNull);
    // Ranked species and unknown names behave as before.
    expect(isInChampions('Garchomp', format: ChampionsFormat.singles), isTrue);
    expect(isInChampions('No Such Pokémon', format: ChampionsFormat.singles), isFalse);
  });

  test('Mega entrants are listed explicitly (no form fallback for "Mega X")', () async {
    final names = await pending();
    expect(names, containsAll(['Mega Latias', 'Mega Latios', 'Mega Heatran', 'Mega Tatsugiri']));
  });
}
