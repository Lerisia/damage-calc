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
    // The asset list is transient (empty between patches), so stand in
    // a species that no usage table ranks.
    final dex = await loadPokedex();
    final outsider = dex
        .firstWhere((p) =>
            championsUsageFor(p.name, format: ChampionsFormat.singles) == null &&
            championsUsageFor(p.name, format: ChampionsFormat.doubles) == null &&
            !p.name.contains(' ('))
        .name;
    expect(isInChampions(outsider, format: ChampionsFormat.singles), isFalse);
    debugPendingSpecies = {outsider};
    try {
      expect(isInChampions(outsider, format: ChampionsFormat.singles), isTrue);
      expect(isInChampions(outsider, format: ChampionsFormat.doubles), isTrue);
      // A form of a pending species counts through its base name.
      expect(isInChampions('$outsider (Some Form)', format: ChampionsFormat.singles), isTrue);
      // No usage data is invented for them.
      expect(championsUsageFor(outsider, format: ChampionsFormat.singles), isNull);
    } finally {
      debugPendingSpecies = null;
    }
    expect(isInChampions(outsider, format: ChampionsFormat.singles), isFalse);
    // Ranked species and unknown names behave as before.
    expect(isInChampions('Garchomp', format: ChampionsFormat.singles), isTrue);
    expect(isInChampions('No Such Pokémon', format: ChampionsFormat.singles), isFalse);
  });

  test('the asset list only holds species both tables have yet to rank', () async {
    await loadChampionsUsage(format: ChampionsFormat.singles);
    await loadChampionsUsage(format: ChampionsFormat.doubles);
    // tools/prune_champions_pending.py drops a name once BOTH formats
    // rank it; a name still listed must be missing from at least one.
    for (final n in await pending()) {
      final ranked = championsUsageFor(n, format: ChampionsFormat.singles) != null &&
          championsUsageFor(n, format: ChampionsFormat.doubles) != null;
      expect(ranked, isFalse, reason: '$n is ranked in both formats but still pending');
    }
  });
}
