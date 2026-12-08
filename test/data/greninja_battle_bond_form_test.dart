import 'package:flutter_test/flutter_test.dart';
import 'package:damage_calc/data/pokedex.dart';
import 'package:damage_calc/models/pokemon.dart';

/// Pokémon Champions 1.3.0 (2026-12-02) adds Greninja's Battle Bond
/// form (ROM text `ZKN_FORM_658_001` = "Battle Bond"). In Champions, as
/// in SV, it does not transform: it is a Greninja whose only ability is
/// Battle Bond. The user chose to model it as a separate form rather
/// than a third ability on the base species, so the usage tables can
/// rank it on its own.
void main() {
  late final List<Pokemon> dex;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    dex = await loadPokedex();
  });

  Pokemon byName(String n) => dex.firstWhere((p) => p.name == n);

  test('Greninja (Battle Bond) is its own dex entry with only Battle Bond', () {
    final bond = byName('Greninja (Battle Bond)');
    expect(bond.abilities, equals(['Battle Bond']));
    expect(bond.dexNumber, equals(658));
    expect(bond.isMega, isFalse);
  });

  test('it shares everything else with Greninja', () {
    final base = byName('Greninja');
    final bond = byName('Greninja (Battle Bond)');
    expect(bond.type1, equals(base.type1));
    expect(bond.type2, equals(base.type2));
    expect(bond.baseStats.hp, equals(base.baseStats.hp));
    expect(bond.baseStats.attack, equals(base.baseStats.attack));
    expect(bond.baseStats.defense, equals(base.baseStats.defense));
    expect(bond.baseStats.spAttack, equals(base.baseStats.spAttack));
    expect(bond.baseStats.spDefense, equals(base.baseStats.spDefense));
    expect(bond.baseStats.speed, equals(base.baseStats.speed));
    expect(bond.weight, equals(base.weight));
    expect(bond.nameKo, startsWith(base.nameKo));
    expect(bond.nameJa, equals(base.nameJa));
  });

  test('it is reached from Greninja through the form toggle in the Mega slot', () {
    final bond = byName('Greninja (Battle Bond)');
    expect(bond.formChange, equals('battle'));
    expect(bond.baseSpecies, equals('Greninja'));
    expect(battleFormFor('Greninja')?.name, equals('Greninja (Battle Bond)'));
  });

  test('it is male-only (ROM personal 0658001 sex = 1)', () {
    expect(byName('Greninja (Battle Bond)').genderRate, equals(0));
    expect(byName('Greninja').genderRate, equals(1));
  });

  test('the base Greninja keeps Torrent / Protean only', () {
    expect(byName('Greninja').abilities, equals(['Torrent', 'Protean']));
  });
}
