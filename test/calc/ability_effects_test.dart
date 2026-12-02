import 'package:flutter_test/flutter_test.dart';
import 'package:damage_calc/models/move.dart';
import 'package:damage_calc/models/move_tags.dart';
import 'package:damage_calc/models/rank.dart';
import 'package:damage_calc/models/stats.dart';
import 'package:damage_calc/models/status.dart';
import 'package:damage_calc/models/terrain.dart';
import 'package:damage_calc/models/type.dart';
import 'package:damage_calc/models/weather.dart';
import 'package:damage_calc/calc/ability_effects.dart';
import 'package:damage_calc/calc/fp_multipliers.dart';
import 'package:damage_calc/calc/move_transform.dart';

void main() {
  // Common test moves
  const physicalNormal = Move(
    name: 'Tackle', nameKo: '몸통박치기', nameJa: 'たいあたり',
    type: PokemonType.normal, category: MoveCategory.physical,
    power: 40, accuracy: 100, pp: 35, tags: [MoveTags.contact],
  );

  const specialFire = Move(
    name: 'Flamethrower', nameKo: '화염방사', nameJa: 'かえんほうしゃ',
    type: PokemonType.fire, category: MoveCategory.special,
    power: 90, accuracy: 100, pp: 15,
  );

  const physicalGround = Move(
    name: 'Earthquake', nameKo: '지진', nameJa: 'じしん',
    type: PokemonType.ground, category: MoveCategory.physical,
    power: 100, accuracy: 100, pp: 10,
  );

  const punchMove = Move(
    name: 'Mach Punch', nameKo: '마하펀치', nameJa: 'マッハパンチ',
    type: PokemonType.fighting, category: MoveCategory.physical,
    power: 40, accuracy: 100, pp: 30, tags: [MoveTags.punch, MoveTags.contact],
  );

  const biteMove = Move(
    name: 'Crunch', nameKo: '깨물어부수기', nameJa: 'かみくだく',
    type: PokemonType.dark, category: MoveCategory.physical,
    power: 80, accuracy: 100, pp: 15, tags: [MoveTags.bite, MoveTags.contact],
  );

  const pulseMove = Move(
    name: 'Dark Pulse', nameKo: '악의파동', nameJa: 'あくのはどう',
    type: PokemonType.dark, category: MoveCategory.special,
    power: 80, accuracy: 100, pp: 15, tags: [MoveTags.pulse],
  );

  const sliceMove = Move(
    name: 'Leaf Blade', nameKo: '리프블레이드', nameJa: 'リーフブレード',
    type: PokemonType.grass, category: MoveCategory.physical,
    power: 90, accuracy: 100, pp: 15, tags: [MoveTags.slice, MoveTags.contact],
  );

  const recoilMove = Move(
    name: 'Flare Blitz', nameKo: '플레어드라이브', nameJa: 'フレアドライブ',
    type: PokemonType.fire, category: MoveCategory.physical,
    power: 120, accuracy: 100, pp: 15, tags: [MoveTags.recoil, MoveTags.contact],
  );

  const soundMove = Move(
    name: 'Bug Buzz', nameKo: '벌레의야단법석', nameJa: 'むしのさざめき',
    type: PokemonType.bug, category: MoveCategory.special,
    power: 90, accuracy: 100, pp: 10, tags: [MoveTags.sound],
  );

  const lowPowerMove = Move(
    name: 'Bullet Seed', nameKo: '씨기관총', nameJa: 'タネマシンガン',
    type: PokemonType.grass, category: MoveCategory.physical,
    power: 25, accuracy: 100, pp: 30,
  );

  const secondaryMove = Move(
    name: 'Ice Beam', nameKo: '냉동빔', nameJa: 'れいとうビーム',
    type: PokemonType.ice, category: MoveCategory.special,
    power: 90, accuracy: 100, pp: 10, tags: [MoveTags.hasSecondary],
  );

  const waterMove = Move(
    name: 'Surf', nameKo: '파도타기', nameJa: 'なみのり',
    type: PokemonType.water, category: MoveCategory.special,
    power: 90, accuracy: 100, pp: 15,
  );

  const steelMove = Move(
    name: 'Flash Cannon', nameKo: '러스터캐논', nameJa: 'ラスターカノン',
    type: PokemonType.steel, category: MoveCategory.special,
    power: 80, accuracy: 100, pp: 10,
  );

  const electricMove = Move(
    name: 'Thunderbolt', nameKo: '10만볼트', nameJa: '10まんボルト',
    type: PokemonType.electric, category: MoveCategory.special,
    power: 90, accuracy: 100, pp: 15,
  );

  const dragonMove = Move(
    name: 'Dragon Pulse', nameKo: '용의파동', nameJa: 'りゅうのはどう',
    type: PokemonType.dragon, category: MoveCategory.special,
    power: 85, accuracy: 100, pp: 10, tags: [MoveTags.pulse],
  );

  const rockMove = Move(
    name: 'Stone Edge', nameKo: '스톤에지', nameJa: 'ストーンエッジ',
    type: PokemonType.rock, category: MoveCategory.physical,
    power: 100, accuracy: 80, pp: 5,
  );

  const grassMove = Move(
    name: 'Energy Ball', nameKo: '에너지볼', nameJa: 'エナジーボール',
    type: PokemonType.grass, category: MoveCategory.special,
    power: 90, accuracy: 100, pp: 10,
  );

  const bugMove = Move(
    name: 'X-Scissor', nameKo: '시저크로스', nameJa: 'シザークロス',
    type: PokemonType.bug, category: MoveCategory.physical,
    power: 80, accuracy: 100, pp: 15, tags: [MoveTags.slice, MoveTags.contact],
  );

  group('Stat modifier abilities', () {
    test('Huge Power / Pure Power doubles attack', () {
      final hp = getAbilityEffect('Huge Power', move: physicalNormal);
      final pp = getAbilityEffect('Pure Power', move: physicalNormal);
      expect(hp.statModifiers.attack, equals(2.0));
      expect(pp.statModifiers.attack, equals(2.0));
    });

    test('Gorilla Tactics boosts attack by 1.5x', () {
      final effect = getAbilityEffect('Gorilla Tactics', move: physicalNormal);
      expect(effect.statModifiers.attack, equals(1.5));
    });

    test('Hustle boosts attack by 1.5x', () {
      final effect = getAbilityEffect('Hustle', move: physicalNormal);
      expect(effect.statModifiers.attack, equals(1.5));
    });
  });

  group('Tag-based power abilities', () {
    test('Tough Claws boosts contact moves by 1.3x', () {
      expect(getAbilityEffect('Tough Claws', move: physicalNormal).powerModifier, equals(kFp1_3));
      expect(getAbilityEffect('Tough Claws', move: physicalGround).powerModifier, equals(1.0));
    });

    test('Iron Fist boosts punch moves by 1.2x', () {
      expect(getAbilityEffect('Iron Fist', move: punchMove).powerModifier, equals(kFp1_2));
      expect(getAbilityEffect('Iron Fist', move: physicalNormal).powerModifier, equals(1.0));
    });

    test('Strong Jaw boosts bite moves by 1.5x', () {
      expect(getAbilityEffect('Strong Jaw', move: biteMove).powerModifier, equals(1.5));
    });

    test('Mega Launcher boosts pulse moves by 1.5x', () {
      expect(getAbilityEffect('Mega Launcher', move: pulseMove).powerModifier, equals(1.5));
    });

    test('Sharpness boosts slice moves by 1.5x', () {
      expect(getAbilityEffect('Sharpness', move: sliceMove).powerModifier, equals(1.5));
    });

    test('Reckless boosts recoil moves by 1.2x', () {
      expect(getAbilityEffect('Reckless', move: recoilMove).powerModifier, equals(kFp1_2));
    });

    test('Punk Rock boosts sound moves by 1.3x', () {
      expect(getAbilityEffect('Punk Rock', move: soundMove).powerModifier, equals(kFp1_3));
    });

    test('Technician boosts moves with power <= 60', () {
      expect(getAbilityEffect('Technician', move: lowPowerMove).powerModifier, equals(1.5));
      expect(getAbilityEffect('Technician', move: specialFire).powerModifier, equals(1.0));
    });

    test('Sheer Force boosts moves with secondary effects', () {
      expect(getAbilityEffect('Sheer Force', move: secondaryMove).powerModifier, equals(kFp1_3));
      expect(getAbilityEffect('Sheer Force', move: physicalGround).powerModifier, equals(1.0));
    });
  });

  group('STAB and type-based', () {
    test('Adaptability sets STAB to 2.0x', () {
      expect(getAbilityEffect('Adaptability', move: physicalNormal).stabOverride, equals(2.0));
    });

    test('Steelworker boosts steel moves by 1.5x (atMods)', () {
      // Routed through atMods (statModifiers) to match Showdown
      // gen789.ts; the move's category picks the relevant slot.
      expect(getAbilityEffect('Steelworker', move: steelMove).statModifiers.attack, equals(1.5));
      expect(getAbilityEffect('Steelworker', move: steelMove).statModifiers.spAttack, equals(1.5));
      expect(getAbilityEffect('Steelworker', move: specialFire).statModifiers.attack, equals(1.0));
    });

    test('Transistor boosts electric moves by 1.3x (atMods)', () {
      expect(getAbilityEffect('Transistor', move: electricMove).statModifiers.attack, equals(kFp1_3));
      expect(getAbilityEffect('Transistor', move: electricMove).statModifiers.spAttack, equals(kFp1_3));
    });

    test("Dragon's Maw boosts dragon moves by 1.5x (atMods)", () {
      expect(getAbilityEffect("Dragon's Maw", move: dragonMove).statModifiers.attack, equals(1.5));
    });

    test('Rocky Payload boosts rock moves by 1.5x (atMods)', () {
      expect(getAbilityEffect('Rocky Payload', move: rockMove).statModifiers.attack, equals(1.5));
    });

    test('Water Bubble boosts water moves by 2.0x (atMods)', () {
      expect(getAbilityEffect('Water Bubble', move: waterMove).statModifiers.attack, equals(2.0));
      expect(getAbilityEffect('Water Bubble', move: waterMove).statModifiers.spAttack, equals(2.0));
    });
  });

  group('Weather/Terrain conditional abilities', () {
    test('Solar Power boosts spAttack in sun/harsh sun', () {
      expect(getAbilityEffect('Solar Power', move: specialFire, weather: Weather.sun).statModifiers.spAttack, equals(1.5));
      expect(getAbilityEffect('Solar Power', move: specialFire, weather: Weather.harshSun).statModifiers.spAttack, equals(1.5));
      expect(getAbilityEffect('Solar Power', move: specialFire, weather: Weather.none).statModifiers.spAttack, equals(1.0));
    });

    test('Sand Force boosts ground/rock/steel in sandstorm', () {
      expect(getAbilityEffect('Sand Force', move: physicalGround, weather: Weather.sandstorm).powerModifier, equals(kFp1_3));
      expect(getAbilityEffect('Sand Force', move: steelMove, weather: Weather.sandstorm).powerModifier, equals(kFp1_3));
      expect(getAbilityEffect('Sand Force', move: specialFire, weather: Weather.sandstorm).powerModifier, equals(1.0));
      expect(getAbilityEffect('Sand Force', move: physicalGround, weather: Weather.sun).powerModifier, equals(1.0));
    });

    test('Orichalcum Pulse boosts attack in sun/harsh sun', () {
      expect(getAbilityEffect('Orichalcum Pulse', move: physicalNormal, weather: Weather.sun).statModifiers.attack, closeTo(5325/4096, 0.001));
      expect(getAbilityEffect('Orichalcum Pulse', move: physicalNormal, weather: Weather.none).statModifiers.attack, equals(1.0));
    });

    test('Hadron Engine boosts spAttack in electric terrain', () {
      expect(getAbilityEffect('Hadron Engine', move: electricMove, terrain: Terrain.electric).statModifiers.spAttack, closeTo(5325/4096, 0.001));
      expect(getAbilityEffect('Hadron Engine', move: electricMove, terrain: Terrain.none).statModifiers.spAttack, equals(1.0));
    });

    test('Flower Gift boosts attack and spDefense in sun', () {
      final effect = getAbilityEffect('Flower Gift', move: physicalNormal, weather: Weather.sun);
      expect(effect.statModifiers.attack, equals(1.5));
      expect(effect.statModifiers.spDefense, equals(1.5));
      final noSun = getAbilityEffect('Flower Gift', move: physicalNormal, weather: Weather.rain);
      expect(noSun.statModifiers.attack, equals(1.0));
    });
  });

  group('HP conditional abilities', () {
    test('Blaze/Overgrow/Torrent/Swarm boost at HP <= 33%', () {
      // Routed through atMods (statModifiers.attack / spAttack at
      // 1.5×) to match Showdown gen789.ts. Both stat slots are set
      // so the move's category picks the relevant one downstream.
      expect(getAbilityEffect('Blaze', move: specialFire, hpPercent: 33).statModifiers.spAttack, equals(1.5));
      expect(getAbilityEffect('Blaze', move: specialFire, hpPercent: 34).statModifiers.spAttack, equals(1.0));
      // Wrong move type: still 1.0 in both atk and spa slots.
      expect(getAbilityEffect('Blaze', move: waterMove, hpPercent: 10).statModifiers.attack, equals(1.0));
      expect(getAbilityEffect('Overgrow', move: grassMove, hpPercent: 20).statModifiers.spAttack, equals(1.5));
      expect(getAbilityEffect('Torrent', move: waterMove, hpPercent: 10).statModifiers.attack, equals(1.5));
      expect(getAbilityEffect('Swarm', move: bugMove, hpPercent: 5).statModifiers.spAttack, equals(1.5));
    });
  });

  group('Protosynthesis / Quark Drive', () {
    const highAtkStats = Stats(hp: 100, attack: 150, defense: 80, spAttack: 100, spDefense: 80, speed: 120);
    const highSpeStats = Stats(hp: 100, attack: 80, defense: 80, spAttack: 80, spDefense: 80, speed: 150);

    test('Protosynthesis boosts highest stat in sun', () {
      final effect = getAbilityEffect('Protosynthesis', move: physicalNormal, weather: Weather.sun, actualStats: highAtkStats);
      expect(effect.statModifiers.attack, closeTo(5325/4096, 0.001));
    });

    test('Protosynthesis boosts speed by 1.5x if highest', () {
      final effect = getAbilityEffect('Protosynthesis', move: physicalNormal, weather: Weather.sun, actualStats: highSpeStats);
      expect(effect.statModifiers.speed, equals(1.5));
    });

    test('Protosynthesis activates with booster-energy without sun', () {
      final effect = getAbilityEffect('Protosynthesis', move: physicalNormal, weather: Weather.none, heldItem: 'booster-energy', actualStats: highAtkStats);
      expect(effect.statModifiers.attack, closeTo(5325/4096, 0.001));
    });

    test('Protosynthesis inactive without sun or booster-energy', () {
      final effect = getAbilityEffect('Protosynthesis', move: physicalNormal, weather: Weather.none, actualStats: highAtkStats);
      expect(effect.statModifiers.attack, equals(1.0));
    });

    test('Quark Drive boosts highest stat in electric terrain', () {
      final effect = getAbilityEffect('Quark Drive', move: electricMove, terrain: Terrain.electric, actualStats: highAtkStats);
      expect(effect.statModifiers.attack, closeTo(5325/4096, 0.001));
    });

    test('Quark Drive activates with booster-energy without terrain', () {
      final effect = getAbilityEffect('Quark Drive', move: electricMove, terrain: Terrain.none, heldItem: 'booster-energy', actualStats: highAtkStats);
      expect(effect.statModifiers.attack, closeTo(5325/4096, 0.001));
    });
  });

  group('Critical and status abilities', () {
    test('Sniper has no direct ability effect (routed through finalMods)', () {
      // Sniper's +50 % crit damage now rides in damage_calculator's
      // finalMods chain (not as a criticalOverride on the ability
      // effect). The ability lookup itself returns the default
      // effect; the +50 % is applied bit-for-bit like @smogon/calc.
      final effect = getAbilityEffect('Sniper', move: physicalNormal);
      expect(effect.criticalOverride, isNull);
      expect(effect.powerModifier, equals(1.0));
    });

    test('Guts boosts attack when statused', () {
      expect(getAbilityEffect('Guts', move: physicalNormal, status: StatusCondition.burn).statModifiers.attack, equals(1.5));
      expect(getAbilityEffect('Guts', move: physicalNormal, status: StatusCondition.none).statModifiers.attack, equals(1.0));
    });

    test('Toxic Boost boosts physical power when poisoned only', () {
      // Routed through bpMods (powerModifier) per Showdown. Champions
      // 1.3.0 doubles the power (ROM ability text); main series is ×1.5.
      expect(getAbilityEffect('Toxic Boost', move: physicalNormal, status: StatusCondition.poison).powerModifier, equals(2.0));
      expect(getAbilityEffect('Toxic Boost', move: physicalNormal, status: StatusCondition.badlyPoisoned).powerModifier, equals(2.0));
      expect(getAbilityEffect('Toxic Boost', move: physicalNormal, status: StatusCondition.burn).powerModifier, equals(1.0));
      // Special move under Toxic Boost does NOT get the boost.
      expect(getAbilityEffect('Toxic Boost', move: specialFire, status: StatusCondition.poison).powerModifier, equals(1.0));
    });

    test('Flare Boost boosts special power when burned only', () {
      // Routed through bpMods per Showdown.
      expect(getAbilityEffect('Flare Boost', move: specialFire, status: StatusCondition.burn).powerModifier, equals(1.5));
      expect(getAbilityEffect('Flare Boost', move: specialFire, status: StatusCondition.poison).powerModifier, equals(1.0));
      // Physical move under Flare Boost does NOT get the boost.
      expect(getAbilityEffect('Flare Boost', move: physicalNormal, status: StatusCondition.burn).powerModifier, equals(1.0));
    });
  });

  group('Defensive ability effects', () {
    test('Fur Coat doubles defense', () {
      final effect = getDefensiveAbilityEffect('Fur Coat');
      expect(effect.defModifier, equals(2.0));
      expect(effect.spdModifier, equals(1.0));
    });

    test('Ice Scales halves special damage via damage multiplier', () {
      final effect = getDefensiveAbilityEffect('Ice Scales');
      expect(effect.spdModifier, equals(1.0));
      final mult = getDefensiveAbilityDamageMultiplier(
          'Ice Scales', move: specialFire);
      expect(mult, equals(0.5));
    });

    test('Fluffy halves contact damage via damage multiplier', () {
      final effect = getDefensiveAbilityEffect('Fluffy');
      expect(effect.defModifier, equals(1.0));
      final mult = getDefensiveAbilityDamageMultiplier(
          'Fluffy', move: physicalNormal);
      expect(mult, equals(0.5));
    });

    test('Fluffy doubles Fire damage (non-contact special)', () {
      // Flamethrower — Fire, non-contact → straight ×2.
      final mult = getDefensiveAbilityDamageMultiplier(
          'Fluffy', move: specialFire);
      expect(mult, equals(2.0));
    });

    test('Fluffy cancels on Fire-type contact moves (×2 × ×0.5 = ×1)', () {
      // Fire Punch is Fire-type AND makes contact — the two Fluffy
      // modifiers apply independently and cancel to ×1.0. This is
      // the case the prior early-return-on-Fire logic mishandled.
      const firePunch = Move(
        name: 'Fire Punch', nameKo: '불꽃펀치', nameJa: 'ほのおのパンチ',
        type: PokemonType.fire, category: MoveCategory.physical,
        power: 75, accuracy: 100, pp: 15,
        tags: [MoveTags.punch, MoveTags.contact],
      );
      final mult = getDefensiveAbilityDamageMultiplier(
          'Fluffy', move: firePunch);
      expect(mult, equals(1.0));
    });

    test('Fluffy is a no-op on non-Fire non-contact moves', () {
      // Earthquake — Ground, non-contact → ×1.0.
      final mult = getDefensiveAbilityDamageMultiplier(
          'Fluffy', move: physicalGround);
      expect(mult, equals(1.0));
    });

    test('Marvel Scale boosts defense when statused', () {
      expect(getDefensiveAbilityEffect('Marvel Scale', status: StatusCondition.burn).defModifier, equals(1.5));
      expect(getDefensiveAbilityEffect('Marvel Scale', status: StatusCondition.none).defModifier, equals(1.0));
    });
  });

  group('Analytic', () {
    test('boosts power by 1.3x when slower', () {
      final effect = getAbilityEffect('Analytic', move: physicalNormal,
          actualStats: const Stats(hp: 100, attack: 100, defense: 100, spAttack: 100, spDefense: 100, speed: 80),
          opponentSpeed: 100);
      expect(effect.powerModifier, equals(kFp1_3));
    });

    test('no effect when strictly faster, active at equal speed', () {
      // Matches @smogon/calc gen789.ts (`turnOrder !== 'first'`):
      // Analytic activates when attacker is slower OR equal speed.
      final faster = getAbilityEffect('Analytic', move: physicalNormal,
          actualStats: const Stats(hp: 100, attack: 100, defense: 100, spAttack: 100, spDefense: 100, speed: 120),
          opponentSpeed: 100);
      expect(faster.powerModifier, equals(1.0));
      final same = getAbilityEffect('Analytic', move: physicalNormal,
          actualStats: const Stats(hp: 100, attack: 100, defense: 100, spAttack: 100, spDefense: 100, speed: 100),
          opponentSpeed: 100);
      expect(same.powerModifier, equals(kFp1_3));
    });
  });

  group('Rivalry variants', () {
    test('Rivalry Same boosts by 1.25x', () {
      expect(getAbilityEffect('Rivalry Same', move: physicalNormal).powerModifier, equals(1.25));
    });

    test('Rivalry Opposite reduces to 0.75x', () {
      expect(getAbilityEffect('Rivalry Opposite', move: physicalNormal).powerModifier, equals(0.75));
    });

    test('Rivalry None has no effect', () {
      expect(getAbilityEffect('Rivalry None', move: physicalNormal).powerModifier, equals(1.0));
    });

    test('Rivalry base has no effect', () {
      expect(getAbilityEffect('Rivalry', move: physicalNormal).powerModifier, equals(1.0));
    });
  });

  group('Slow Start', () {
    // Slow Start (Regigigas): the first 5 turns halve Attack and Speed;
    // after 5 turns ('Ended') there is no effect.
    test('Slow Start Active halves Attack and Speed', () {
      final e = getAbilityEffect('Slow Start Active', move: physicalNormal);
      expect(e.statModifiers.attack, equals(0.5));
      expect(e.statModifiers.speed, equals(0.5));
    });

    test('Slow Start Active leaves Sp.Atk untouched', () {
      final e = getAbilityEffect('Slow Start Active', move: specialFire);
      expect(e.statModifiers.spAttack, equals(1.0));
    });

    test('Slow Start Ended has no effect', () {
      final e = getAbilityEffect('Slow Start Ended', move: physicalNormal);
      expect(e.statModifiers.attack, equals(1.0));
      expect(e.statModifiers.speed, equals(1.0));
    });

    test('getSpeedAbilityModifier reflects Slow Start state', () {
      expect(getSpeedAbilityModifier('Slow Start Active'), equals(0.5));
      expect(getSpeedAbilityModifier('Slow Start Ended'), equals(1.0));
    });
  });

  group('Stakeout', () {
    // Stakeout: ×2 against a target that switched in this turn. Doubles
    // both Attack and Sp.Atk so it covers physical and special moves.
    test('Stakeout Active doubles Attack and Sp.Atk', () {
      final phys = getAbilityEffect('Stakeout Active', move: physicalNormal);
      final spec = getAbilityEffect('Stakeout Active', move: specialFire);
      expect(phys.statModifiers.attack, equals(2.0));
      expect(spec.statModifiers.spAttack, equals(2.0));
    });

    test('Stakeout Inactive has no effect', () {
      final e = getAbilityEffect('Stakeout Inactive', move: physicalNormal);
      expect(e.statModifiers.attack, equals(1.0));
      expect(e.statModifiers.spAttack, equals(1.0));
    });
  });

  group('Flash Fire', () {
    // Flash Fire: once the user has absorbed a Fire move ('Flash Fire
    // Active'), its own Fire moves get ×1.5 on the offensive stat
    // (@smogon/calc atMods 6144, physical and special alike). Before
    // that ('Flash Fire Inactive') it only grants the Fire immunity.
    test('Flash Fire Active boosts Fire moves by 1.5 on Atk and Sp.Atk', () {
      final e = getAbilityEffect('Flash Fire Active', move: specialFire);
      expect(e.statModifiers.attack, equals(1.5));
      expect(e.statModifiers.spAttack, equals(1.5));
    });

    test('Flash Fire Active leaves non-Fire moves alone', () {
      final e = getAbilityEffect('Flash Fire Active', move: physicalNormal);
      expect(e.statModifiers.attack, equals(1.0));
      expect(e.statModifiers.spAttack, equals(1.0));
    });

    test('Flash Fire Inactive has no offensive effect', () {
      final e = getAbilityEffect('Flash Fire Inactive', move: specialFire);
      expect(e.statModifiers.attack, equals(1.0));
      expect(e.statModifiers.spAttack, equals(1.0));
    });

    test('both states stay immune to Fire', () {
      expect(isAbilityTypeImmune('Flash Fire Inactive', PokemonType.fire), isTrue);
      expect(isAbilityTypeImmune('Flash Fire Active', PokemonType.fire), isTrue);
      expect(isAbilityTypeImmune('Flash Fire Active', PokemonType.water), isFalse);
    });
  });

  group('Speed ability modifiers', () {
    test('Swift Swim doubles speed in rain/heavy rain', () {
      expect(getSpeedAbilityModifier('Swift Swim', weather: Weather.rain), equals(2.0));
      expect(getSpeedAbilityModifier('Swift Swim', weather: Weather.heavyRain), equals(2.0));
      expect(getSpeedAbilityModifier('Swift Swim', weather: Weather.sun), equals(1.0));
    });

    test('Chlorophyll doubles speed in sun/harsh sun', () {
      expect(getSpeedAbilityModifier('Chlorophyll', weather: Weather.sun), equals(2.0));
      expect(getSpeedAbilityModifier('Chlorophyll', weather: Weather.harshSun), equals(2.0));
      expect(getSpeedAbilityModifier('Chlorophyll', weather: Weather.rain), equals(1.0));
    });

    test('Sand Rush doubles speed in sandstorm', () {
      expect(getSpeedAbilityModifier('Sand Rush', weather: Weather.sandstorm), equals(2.0));
      expect(getSpeedAbilityModifier('Sand Rush', weather: Weather.sun), equals(1.0));
    });

    test('Slush Rush doubles speed in snow', () {
      expect(getSpeedAbilityModifier('Slush Rush', weather: Weather.snow), equals(2.0));
    });

    test('Surge Surfer doubles speed in electric terrain', () {
      expect(getSpeedAbilityModifier('Surge Surfer', terrain: Terrain.electric), equals(2.0));
      expect(getSpeedAbilityModifier('Surge Surfer', terrain: Terrain.grassy), equals(1.0));
    });

    test('Quick Feet 1.5x when statused', () {
      expect(getSpeedAbilityModifier('Quick Feet', status: StatusCondition.burn), equals(1.5));
      expect(getSpeedAbilityModifier('Quick Feet'), equals(1.0));
    });
  });

  group('Type immunity abilities', () {
    test('Volt Absorb immune to electric', () {
      expect(isAbilityTypeImmune('Volt Absorb', PokemonType.electric), isTrue);
    });
    test('Volt Absorb not immune to water', () {
      expect(isAbilityTypeImmune('Volt Absorb', PokemonType.water), isFalse);
    });
    test('Water Absorb immune to water', () {
      expect(isAbilityTypeImmune('Water Absorb', PokemonType.water), isTrue);
    });
    test('Dry Skin immune to water', () {
      expect(isAbilityTypeImmune('Dry Skin', PokemonType.water), isTrue);
    });
    test('Flash Fire immune to fire', () {
      expect(isAbilityTypeImmune('Flash Fire', PokemonType.fire), isTrue);
    });
    test('Sap Sipper immune to grass', () {
      expect(isAbilityTypeImmune('Sap Sipper', PokemonType.grass), isTrue);
    });
    test('Lightning Rod immune to electric', () {
      expect(isAbilityTypeImmune('Lightning Rod', PokemonType.electric), isTrue);
    });
    test('Storm Drain immune to water', () {
      expect(isAbilityTypeImmune('Storm Drain', PokemonType.water), isTrue);
    });
    test('Motor Drive immune to electric', () {
      expect(isAbilityTypeImmune('Motor Drive', PokemonType.electric), isTrue);
    });
    test('Earth Eater immune to ground', () {
      expect(isAbilityTypeImmune('Earth Eater', PokemonType.ground), isTrue);
    });
    test('Well-Baked Body immune to fire', () {
      expect(isAbilityTypeImmune('Well-Baked Body', PokemonType.fire), isTrue);
    });
    test('unrelated ability not immune', () {
      expect(isAbilityTypeImmune('Intimidate', PokemonType.fire), isFalse);
    });
  });

  group('Parental Bond eligibility', () {
    test('eligible: simple physical move', () {
      expect(isParentalBondEligible(physicalNormal), isTrue);
    });

    test('eligible: simple special move', () {
      expect(isParentalBondEligible(specialFire), isTrue);
    });

    test('ineligible: already multi-hit (Bullet Seed)', () {
      const bulletSeed = Move(
        name: 'Bullet Seed', nameKo: '불릿시드', nameJa: 'タネマシンガン',
        type: PokemonType.grass, category: MoveCategory.physical,
        power: 25, accuracy: 100, pp: 30, minHits: 2, maxHits: 5,
      );
      expect(isParentalBondEligible(bulletSeed), isFalse);
    });

    test('ineligible: charge-turn move (Solar Beam)', () {
      const solarBeam = Move(
        name: 'Solar Beam', nameKo: '솔라빔', nameJa: 'ソーラービーム',
        type: PokemonType.grass, category: MoveCategory.special,
        power: 120, accuracy: 100, pp: 10,
      );
      expect(isParentalBondEligible(solarBeam), isFalse);
    });

    test('ineligible: charge-turn move (Fly)', () {
      const fly = Move(
        name: 'Fly', nameKo: '공중날기', nameJa: 'そらをとぶ',
        type: PokemonType.flying, category: MoveCategory.physical,
        power: 90, accuracy: 95, pp: 15,
      );
      expect(isParentalBondEligible(fly), isFalse);
    });

    test('ineligible: self-destruct (Explosion)', () {
      const explosion = Move(
        name: 'Explosion', nameKo: '대폭발', nameJa: 'だいばくはつ',
        type: PokemonType.normal, category: MoveCategory.physical,
        power: 250, accuracy: 100, pp: 5,
      );
      expect(isParentalBondEligible(explosion), isFalse);
    });

    test('ineligible: Fling', () {
      const fling = Move(
        name: 'Fling', nameKo: '투척', nameJa: 'なげつける',
        type: PokemonType.dark, category: MoveCategory.physical,
        power: 30, accuracy: 100, pp: 10,
      );
      expect(isParentalBondEligible(fling), isFalse);
    });

    test('ineligible: status move', () {
      const growl = Move(
        name: 'Growl', nameKo: '울음소리', nameJa: 'なきごえ',
        type: PokemonType.normal, category: MoveCategory.status,
        power: 0, accuracy: 100, pp: 40,
      );
      expect(isParentalBondEligible(growl), isFalse);
    });

    test('ineligible: OHKO move', () {
      const fissure = Move(
        name: 'Fissure', nameKo: '땅가르기', nameJa: 'じわれ',
        type: PokemonType.ground, category: MoveCategory.physical,
        power: 0, accuracy: 30, pp: 5,
        tags: [MoveTags.ohko],
      );
      expect(isParentalBondEligible(fissure), isFalse);
    });

    test('eligible: recharge move (Hyper Beam) still double-hits', () {
      const hyperBeam = Move(
        name: 'Hyper Beam', nameKo: '파괴광선', nameJa: 'はかいこうせん',
        type: PokemonType.normal, category: MoveCategory.special,
        power: 150, accuracy: 90, pp: 5,
      );
      expect(isParentalBondEligible(hyperBeam), isTrue);
    });

    test('fixed-damage classification: Seismic Toss full-power 2nd hit', () {
      const seismicToss = Move(
        name: 'Seismic Toss', nameKo: '지구던지기', nameJa: 'ちきゅうなげ',
        type: PokemonType.fighting, category: MoveCategory.physical,
        power: 0, accuracy: 100, pp: 20,
        tags: [MoveTags.fixedLevel],
      );
      expect(isParentalBondEligible(seismicToss), isTrue);
      expect(isParentalBondFixedFullPower(seismicToss), isTrue);
    });

    test('fixed-damage classification: Super Fang', () {
      const superFang = Move(
        name: 'Super Fang', nameKo: '엄청난이빨', nameJa: 'いかりのまえば',
        type: PokemonType.normal, category: MoveCategory.physical,
        power: 0, accuracy: 90, pp: 10,
        tags: [MoveTags.fixedHalfHp],
      );
      expect(isParentalBondFixedFullPower(superFang), isTrue);
    });

    test('ability effect no longer applies power modifier', () {
      final effect = getAbilityEffect('Parental Bond', move: physicalNormal);
      expect(effect.powerModifier, equals(1.0));
    });
  });

  // ====================================================================
  // Unaware (천진) — defender ignores the attacker's stat-rank changes
  // for whichever stat is being used offensively. The set of "offensive
  // stats" depends on the move:
  //   - Tackle / most physical → attack rank zeroed
  //   - Psychic / most special → spAttack rank zeroed
  //   - Body Press → attacker's defense rank counts as the offensive
  //     stat, so it must be zeroed too (this is the regression we're
  //     guarding against)
  //   - Photon Geyser → both attack and spAttack zeroed
  //   - Stored Power → power is computed from raw rank in
  //     move_transform; Unaware only zeroes the rank used for the
  //     stat formula. Tested separately at the move-transform layer.
  // ====================================================================

  group('Unaware: getEffectiveOffensiveRank', () {
    const boostedRank = Rank(
        attack: 6, defense: 6, spAttack: 6, spDefense: 0, speed: 0);

    test('zeros attack rank for physical move', () {
      final r = getEffectiveOffensiveRank(
        rank: boostedRank,
        offensiveStat: OffensiveStat.attack,
        isCritical: false,
        attackerAbility: null,
        defenderAbility: 'Unaware',
      );
      expect(r.attack, equals(0));
      // Other ranks unaffected — defense/spDefense are still part of
      // the defender's role on the same Pokémon if it's also tanking.
      expect(r.defense, equals(6));
      expect(r.spAttack, equals(6));
    });

    test('zeros spAttack rank for special move', () {
      final r = getEffectiveOffensiveRank(
        rank: boostedRank,
        offensiveStat: OffensiveStat.spAttack,
        isCritical: false,
        attackerAbility: null,
        defenderAbility: 'Unaware',
      );
      expect(r.attack, equals(6));
      expect(r.spAttack, equals(0));
    });

    test('Body Press: zeros attacker defense rank (regression)', () {
      // Without this case, an attacker with +6 Def using Body Press
      // would still hit a defender with Unaware for full boosted
      // damage — Bulbapedia's Unaware spec explicitly covers this.
      final r = getEffectiveOffensiveRank(
        rank: boostedRank,
        offensiveStat: OffensiveStat.defense,
        isCritical: false,
        attackerAbility: null,
        defenderAbility: 'Unaware',
      );
      expect(r.defense, equals(0),
          reason: 'Unaware must zero defender-perspective offensive '
              'rank when Body Press uses Defense as the attack stat');
      expect(r.attack, equals(6));
      expect(r.spAttack, equals(6));
    });

    test('Photon Geyser: zeros both attack and spAttack', () {
      final r = getEffectiveOffensiveRank(
        rank: boostedRank,
        offensiveStat: OffensiveStat.higherAttack,
        isCritical: false,
        attackerAbility: null,
        defenderAbility: 'Unaware',
      );
      expect(r.attack, equals(0));
      expect(r.spAttack, equals(0));
      // Defense rank stays — Photon Geyser doesn't use it offensively.
      expect(r.defense, equals(6));
    });

    test('Mold Breaker on attacker bypasses defender Unaware', () {
      final r = getEffectiveOffensiveRank(
        rank: boostedRank,
        offensiveStat: OffensiveStat.defense,
        isCritical: false,
        attackerAbility: 'Mold Breaker',
        defenderAbility: 'Unaware',
      );
      // Defense rank should remain since Mold Breaker ignores Unaware.
      expect(r.defense, equals(6));
    });

    test('no Unaware on defender → ranks pass through', () {
      final r = getEffectiveOffensiveRank(
        rank: boostedRank,
        offensiveStat: OffensiveStat.defense,
        isCritical: false,
        attackerAbility: null,
        defenderAbility: null,
      );
      expect(r.defense, equals(6));
      expect(r.attack, equals(6));
    });
  });

  group('Unaware × Stored Power: power scales with rank but stat is base', () {
    // Stored Power's power is computed in move_transform from the
    // attacker's raw rank — Unaware on the defender must NOT shrink
    // the move's power, even though it shrinks the actual stat used.
    const storedPower = Move(
      name: 'Stored Power', nameKo: '어시스트파워', nameJa: 'アシストパワー',
      type: PokemonType.psychic, category: MoveCategory.special,
      power: 20, accuracy: 100, pp: 10, tags: [MoveTags.rankPower],
    );

    test('power = 20 + 20×total positive boosts (raw rank)', () {
      // attacker rank: +6 spAttack → power = 20 + 20*6 = 140
      final transformed = transformMove(
        storedPower,
        const MoveContext(
          rank: Rank(spAttack: 6),
        ),
      );
      expect(transformed.move.power, equals(140));
    });

    test('power preserved even when defender has Unaware', () {
      // Same raw rank; transformMove doesn't take defender ability —
      // the rank-based power is computed independently of Unaware,
      // which is the spec we're documenting here. Unaware's effect
      // on the actual offensive stat is exercised in the
      // damage_calculator tests.
      final transformed = transformMove(
        storedPower,
        const MoveContext(
          rank: Rank(spAttack: 6),
        ),
      );
      expect(transformed.move.power, equals(140));
    });
  });

  group('abilityAdjustedDefensiveMultiplier — for dex chart / search', () {
    test('no ability → pure type chart (Charizard Fire/Flying vs Rock = 4×)',
        () {
      final m = abilityAdjustedDefensiveMultiplier(
          PokemonType.rock, PokemonType.fire, PokemonType.flying);
      expect(m, 4.0);
    });

    test('no ability → ground is immune to flying (Charizard) at 0×', () {
      final m = abilityAdjustedDefensiveMultiplier(
          PokemonType.ground, PokemonType.fire, PokemonType.flying);
      expect(m, 0.0);
    });

    test('Levitate makes Ground 0× (Gengar baseline already immune via Ghost)',
        () {
      // Use a non-ghost type so we can isolate Levitate's effect.
      final m = abilityAdjustedDefensiveMultiplier(
          PokemonType.ground, PokemonType.psychic, null,
          ability: 'Levitate');
      expect(m, 0.0);
    });

    test('Thick Fat halves Fire and Ice (Snorlax Normal)', () {
      final fire = abilityAdjustedDefensiveMultiplier(
          PokemonType.fire, PokemonType.normal, null,
          ability: 'Thick Fat');
      final ice = abilityAdjustedDefensiveMultiplier(
          PokemonType.ice, PokemonType.normal, null,
          ability: 'Thick Fat');
      final other = abilityAdjustedDefensiveMultiplier(
          PokemonType.water, PokemonType.normal, null,
          ability: 'Thick Fat');
      expect(fire, 0.5);
      expect(ice, 0.5);
      expect(other, 1.0);
    });

    test('Flash Fire makes Fire 0× (Heatran Fire/Steel)', () {
      final m = abilityAdjustedDefensiveMultiplier(
          PokemonType.fire, PokemonType.fire, PokemonType.steel,
          ability: 'Flash Fire');
      expect(m, 0.0);
    });

    test('Fluffy doubles Fire (creates 2× weakness from neutral)', () {
      final m = abilityAdjustedDefensiveMultiplier(
          PokemonType.fire, PokemonType.normal, null,
          ability: 'Fluffy');
      expect(m, 2.0);
    });

    test('Wonder Guard: only super-effective hits land (Shedinja Bug/Ghost)',
        () {
      // Bug/Ghost: weak to Fire/Flying/Rock/Ghost/Dark, neutral/resist others.
      final fire = abilityAdjustedDefensiveMultiplier(
          PokemonType.fire, PokemonType.bug, PokemonType.ghost,
          ability: 'Wonder Guard');
      final normal = abilityAdjustedDefensiveMultiplier(
          PokemonType.normal, PokemonType.bug, PokemonType.ghost,
          ability: 'Wonder Guard');
      final grass = abilityAdjustedDefensiveMultiplier(
          PokemonType.grass, PokemonType.bug, PokemonType.ghost,
          ability: 'Wonder Guard');
      expect(fire, 2.0); // SE — lands at normal multiplier
      expect(normal, 0.0); // pure-type immune anyway
      expect(grass, 0.0); // resisted → Wonder Guard zeros it
    });

    test('Purifying Salt halves Ghost', () {
      // Use a non-immune defender — Normal is immune to Ghost by the
      // pure type chart so the halving would never have a chance.
      final m = abilityAdjustedDefensiveMultiplier(
          PokemonType.ghost, PokemonType.bug, null,
          ability: 'Purifying Salt');
      expect(m, 0.5);
    });

    test('Water Bubble halves Fire', () {
      final m = abilityAdjustedDefensiveMultiplier(
          PokemonType.fire, PokemonType.water, null,
          ability: 'Water Bubble');
      // Water resists Fire by 0.5×, then Water Bubble halves again → 0.25.
      expect(m, 0.25);
    });
  });
}
