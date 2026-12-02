import 'package:flutter_test/flutter_test.dart';
import 'package:damage_calc/calc/battle_facade.dart';
import 'package:damage_calc/calc/damage_calculator.dart';
import 'package:damage_calc/models/battle_pokemon.dart';
import 'package:damage_calc/models/move.dart';
import 'package:damage_calc/models/move_tags.dart';
import 'package:damage_calc/models/room.dart';
import 'package:damage_calc/models/status.dart';
import 'package:damage_calc/models/terrain.dart';
import 'package:damage_calc/models/type.dart';
import 'package:damage_calc/models/weather.dart';

/// Pokémon Champions 1.3.0 buffs Toxic Boost: the ROM ability text
/// (rom-txt/usa/tokuseiinfo_syn.json, TOKUSEIINFO_SYN_137) says
/// "Doubles the power of the Pokémon's physical moves if the Pokémon is
/// poisoned or badly poisoned" — ×2 where the main series has ×1.5.
/// Guts in the same table is written as "boosted by 50%", so the
/// wording is deliberate. The boost stays in bpMods, so a poisoned
/// Toxic Boost attacker's 80-power move lands exactly like a
/// 160-power move without the ability.
void main() {
  const closeCombat80 = Move(
    name: 'Test Physical 80', nameKo: '', nameJa: '',
    type: PokemonType.fighting, category: MoveCategory.physical,
    power: 80, accuracy: 100, pp: 5, tags: [MoveTags.contact],
  );
  const closeCombat160 = Move(
    name: 'Test Physical 160', nameKo: '', nameJa: '',
    type: PokemonType.fighting, category: MoveCategory.physical,
    power: 160, accuracy: 100, pp: 5, tags: [MoveTags.contact],
  );
  const specialFire80 = Move(
    name: 'Test Special 80', nameKo: '', nameJa: '',
    type: PokemonType.fire, category: MoveCategory.special,
    power: 80, accuracy: 100, pp: 5,
  );

  BattlePokemonState attacker({
    required Move move,
    String ability = 'Toxic Boost',
    StatusCondition status = StatusCondition.poison,
  }) =>
      BattlePokemonState(
        type1: PokemonType.normal, type2: null,
        selectedAbility: ability,
        moves: [move, null, null, null],
        status: status,
      );

  DamageResult damage(BattlePokemonState atk) {
    final def = BattlePokemonState(
        type1: PokemonType.normal, type2: null, selectedAbility: 'Overgrow');
    return DamageCalculator.calculate(
      attacker: atk, defender: def, moveIndex: 0,
      weather: Weather.none, terrain: Terrain.none,
      room: const RoomConditions(), doubles: false,
    );
  }

  int power(BattlePokemonState atk) => BattleFacade.calcOffensivePower(
        state: atk, moveIndex: 0,
        weather: Weather.none, terrain: Terrain.none,
        room: const RoomConditions(),
      )!;

  group('Toxic Boost (Champions ×2)', () {
    test('poisoned physical move hits like a move of double power', () {
      final boosted = damage(attacker(move: closeCombat80));
      final doublePower = damage(
          attacker(move: closeCombat160, ability: 'Overgrow'));
      expect(boosted.minDamage, equals(doublePower.minDamage));
      expect(boosted.maxDamage, equals(doublePower.maxDamage));
    });

    test('badly poisoned counts as poisoned', () {
      final badly = damage(
          attacker(move: closeCombat80, status: StatusCondition.badlyPoisoned));
      final poison = damage(attacker(move: closeCombat80));
      expect(badly.maxDamage, equals(poison.maxDamage));
    });

    test('no boost when healthy, burned, or for special moves', () {
      final plain = damage(attacker(move: closeCombat80, ability: 'Overgrow'));
      expect(damage(attacker(move: closeCombat80, status: StatusCondition.none)).maxDamage,
          equals(plain.maxDamage));
      expect(damage(attacker(move: closeCombat80, status: StatusCondition.burn)).maxDamage,
          lessThan(plain.maxDamage)); // burn halves, no Toxic Boost
      final plainSpecial =
          damage(attacker(move: specialFire80, ability: 'Overgrow'));
      expect(damage(attacker(move: specialFire80)).maxDamage,
          equals(plainSpecial.maxDamage));
    });

    test('offensive power (결정력) doubles too', () {
      final boosted = power(attacker(move: closeCombat80));
      final plain = power(attacker(move: closeCombat80, ability: 'Overgrow'));
      expect(boosted, equals(plain * 2));
    });
  });
}
