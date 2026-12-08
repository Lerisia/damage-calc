import 'package:flutter_test/flutter_test.dart';
import 'package:damage_calc/data/champions_usage.dart';
import 'package:damage_calc/data/movedex.dart';
import 'package:damage_calc/data/pokedex.dart';
import 'package:damage_calc/models/battle_pokemon.dart';
import 'package:damage_calc/models/nature.dart';
import 'package:damage_calc/models/nature_profile.dart';
import 'package:damage_calc/models/pokemon.dart';
import 'package:damage_calc/models/stats.dart';

/// In-battle form changes share the Mega toggle: same slot, same
/// contract — the build the user typed survives, only the species and
/// what follows from it change.
void main() {
  late final Map<String, Pokemon> byName;
  late final Map<String, dynamic> moves;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dex = await loadPokedex();
    byName = {for (final p in dex) p.name: p};
    moves = await loadMovedex();
    await loadChampionsUsage();
  });

  BattlePokemonState build(String species, {String? item}) {
    final s = BattlePokemonState()..applyPokemon(byName[species]!);
    s.level = 50;
    s.nature = NatureProfile.fromNature(Nature.adamant);
    s.ev = const Stats(hp: 4, attack: 252, defense: 0, spAttack: 0, spDefense: 0, speed: 252);
    s.moves[0] = moves['Shadow Sneak'];
    s.moves[1] = moves['Protect'];
    if (item != null) s.selectedItem = item;
    return s;
  }

  test('battleFormFor maps the four Champions pairs', () {
    expect(battleFormFor('Aegislash')?.name, 'Aegislash (Blade Forme)');
    expect(battleFormFor('Palafin')?.name, 'Palafin (Hero Form)');
    expect(battleFormFor('Morpeko')?.name, 'Morpeko (Hangry Mode)');
    expect(battleFormFor('Greninja')?.name, 'Greninja (Battle Bond)');
    expect(battleFormFor('Garchomp'), isNull);
  });

  // Champions 1.3.0: the Battle Bond Greninja is reached from Greninja
  // in the Mega slot (user, 2026-12-08: "사실상 일반 개닌의 다른
  // 메가진화폼으로 취급"). Same stats, only the ability differs.
  test('Greninja ↔ Battle Bond keeps the build and swaps the ability', () {
    final s = build('Greninja', item: 'life-orb');
    expect(s.canToggleForm, isTrue);
    expect(s.canToggleMegaForm, isFalse, reason: 'no stone, so the slot is the form change');
    final base = s.baseStats;
    expect(s.toggleForm(), isTrue);
    expect(s.pokemonName, 'Greninja (Battle Bond)');
    expect(s.isBattleForm, isTrue);
    expect(s.isMega, isFalse);
    expect(s.pokemonAbilities, ['Battle Bond']);
    expect(s.selectedAbility, 'Battle Bond');
    expect(s.baseStats.attack, base.attack);
    expect(s.baseStats.spAttack, base.spAttack);
    expect(s.baseStats.speed, base.speed);
    expect(s.moves[0]?.name, 'Shadow Sneak');
    expect(s.ev.attack, 252);
    expect(s.selectedItem, 'life-orb');
    expect(s.toggleForm(), isTrue);
    expect(s.pokemonName, 'Greninja');
    expect(s.isBattleForm, isFalse);
  });

  test('toggling back lands on the usage-default ability, not the first', () {
    final s = build('Greninja', item: 'life-orb');
    expect(s.selectedAbility, 'Protean', reason: 'fresh load follows the Champions usage top pick');
    expect(s.toggleForm(), isTrue);
    expect(s.selectedAbility, 'Battle Bond');
    expect(s.toggleForm(), isTrue);
    expect(s.pokemonName, 'Greninja');
    expect(s.selectedAbility, 'Protean');
  });

  test('Greninjite wins the slot; the Battle Bond form cannot Mega Evolve', () {
    final s = build('Greninja', item: 'greninjite');
    expect(s.canToggleMegaForm, isTrue);
    expect(s.formToggleTarget?.name, 'Mega Greninja');
    final bond = build('Greninja (Battle Bond)', item: 'greninjite');
    expect(bond.canToggleMegaForm, isFalse);
    expect(bond.formToggleTarget?.name, 'Greninja');
  });

  test('Aegislash ↔ Blade Forme keeps the build and swaps the stats', () {
    final s = build('Aegislash', item: 'leftovers');
    expect(s.canToggleForm, isTrue);
    expect(s.canToggleMegaForm, isFalse, reason: 'no stone, so the slot is the form change');
    final baseAtk = s.baseStats.attack;
    expect(s.toggleForm(), isTrue);
    expect(s.pokemonName, 'Aegislash (Blade Forme)');
    expect(s.isBattleForm, isTrue);
    expect(s.baseStats.attack, greaterThan(baseAtk));
    expect(s.moves[0]?.name, 'Shadow Sneak');
    expect(s.ev.attack, 252);
    expect(s.nature.up, NatureStat.atk);
    expect(s.selectedItem, 'leftovers');
    expect(s.toggleForm(), isTrue);
    expect(s.pokemonName, 'Aegislash');
    expect(s.isBattleForm, isFalse);
  });

  test('Palafin and Morpeko toggle both ways', () {
    for (final (base, form) in [('Palafin', 'Palafin (Hero Form)'), ('Morpeko', 'Morpeko (Hangry Mode)')]) {
      final s = BattlePokemonState()..applyPokemon(byName[base]!);
      expect(s.toggleForm(), isTrue); expect(s.pokemonName, form);
      expect(s.toggleForm(), isTrue); expect(s.pokemonName, base);
    }
  });

  test('a Mega Stone still wins the slot', () {
    final s = BattlePokemonState()..applyPokemon(byName['Charizard']!);
    s.selectedItem = 'charizardite-x';
    expect(s.canToggleMegaForm, isTrue);
    expect(s.formToggleTarget?.name, 'Mega Charizard X');
  });

  test('species with no form have no toggle', () {
    final s = BattlePokemonState()..applyPokemon(byName['Garchomp']!);
    // The usage default item is Garchompite; drop it so only the
    // battle-form side of the toggle is under test here.
    s.selectedItem = null;
    expect(s.canToggleForm, isFalse);
    expect(s.toggleForm(), isFalse);
  });
}
