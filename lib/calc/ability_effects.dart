import 'dart:math' as math;

import '../models/gender.dart';
import 'hp.dart';
import '../models/move.dart';
import '../models/move_tags.dart';
import '../models/rank.dart';
import '../models/stats.dart';
import '../models/status.dart';
import '../models/terrain.dart';
import '../models/type.dart';
import '../models/weather.dart';
import 'type_effectiveness.dart';
import 'move_transform.dart';
import 'fp_multipliers.dart';

// ====== Ability modifier constants ======

/// Stat multiplier constants
const double kDoubleStatBoost = 2.0;
const double kMajorStatBoost = 1.5;
const double kMinorStatBoost = kFp1_3;
const double kHalfStat = 0.5;

/// Power multiplier constants
const double kDoublePower = 2.0;
const double kMajorPowerBoost = 1.5;
const double kMediumPowerBoost = kFp1_3;
const double kMinorPowerBoost = kFp1_2;
const double kParentalBondSecondHit = 0.25; // Gen 7+: 2nd hit power multiplier
const double kRivalrySameGender = 1.25;
const double kRivalryOppositeGender = 0.75;

/// Critical hit override
const double kSniperCritical = 2.25;

/// STAB override
const double kAdaptabilityStab = 2.0;

/// Technician threshold
const int kTechnicianMaxPower = 60;

/// HP threshold for Blaze/Overgrow/Torrent/Swarm/Defeatist
const int kPinchHpThreshold = 33;
const int kDefeatistHpThreshold = 50;

/// Protosynthesis/Quark Drive boost values
/// Protosynthesis / Quark Drive non-speed stat boost: ×1.3 in
/// Showdown's 4096-fp (5325 / 4096 = 1.3000...). Earlier we had this
/// at 5461 / 4096 ≈ 1.333× which made damage 2–3 BP too high in
/// scenarios where Paradox boosted Atk or SpA. The actual game and
/// @smogon/calc both use 1.3.
const double kParadoxStatBoost = 5325.0 / 4096.0;
const double kParadoxSpeedBoost = 1.5;

/// Quick Feet speed boost
const double kQuickFeetSpeed = 1.5;

/// Weather/terrain speed boost
const double kWeatherSpeedBoost = 2.0;

/// Per-stat modifiers from an ability. The offensive path picks
/// `attack` / `spAttack` by *move category* (Body Press is physical
/// → reads `attack`); `speed` is read by the speed calculator;
/// `defense` / `spDefense` are consumed by [getDefensiveAbilityEffect]
/// for abilities like Protosynthesis / Quark Drive when the boosted
/// stat is a defensive one.
class AbilityStatModifiers {
  final double attack;
  final double defense;
  final double spAttack;
  final double spDefense;
  final double speed;

  const AbilityStatModifiers({
    this.attack = 1.0,
    this.defense = 1.0,
    this.spAttack = 1.0,
    this.spDefense = 1.0,
    this.speed = 1.0,
  });
}

/// Effect of an ability on battle calculations
class AbilityEffect {
  final AbilityStatModifiers statModifiers;
  final double powerModifier;
  final double? stabOverride;
  final double? criticalOverride;
  /// Whether all moves get STAB (Protean, Libero).
  final bool forceStab;
  /// Override the attacker's effective weather for offensive calculations.
  /// Used by Mega Sol to apply Sun effects without changing actual weather.
  final Weather? weatherOverride;

  const AbilityEffect({
    this.statModifiers = const AbilityStatModifiers(),
    this.powerModifier = 1.0,
    this.stabOverride,
    this.criticalOverride,
    this.forceStab = false,
    this.weatherOverride,
  });
}

const _defaultEffect = AbilityEffect();

/// Returns the effective offensive weather considering weather-override abilities.
/// Mega Sol applies Sun for the attacker without changing actual field weather.
Weather effectiveOffensiveWeather(Weather weather, {String? ability}) {
  if (ability == 'Mega Sol' &&
      weather != Weather.sun && weather != Weather.harshSun) {
    return Weather.sun;
  }
  return weather;
}

/// Weather as seen by the defender during this attacker's move. Mega
/// Sol additionally negates every weather-based defensive buff on the
/// defender (e.g. Sandstorm → Rock-type SpD × 1.5, Snow → Ice-type
/// Def × 1.5) when it is the one attacking — its description reads
/// "weather effects are negated during the user's attack".
Weather effectiveDefensiveWeatherForAttack(Weather weather,
    {String? attackerAbility}) {
  if (attackerAbility == 'Mega Sol') return Weather.none;
  return weather;
}

/// Returns the offensive effect of [abilityName] given the [move] being used.
///
/// [originalBasePower] is the move's base power before any transformation
/// (e.g. Acrobatics 55 before doubling). Used for Technician's ≤60 check.
/// If null, falls back to [move.power].
AbilityEffect getAbilityEffect(String abilityName, {
  Move? move,
  int? originalBasePower,
  double hpPercent = 100.0,
  Weather weather = Weather.none,
  Terrain terrain = Terrain.none,
  StatusCondition status = StatusCondition.none,
  Stats? actualStats,
  String? heldItem,
  int? opponentSpeed,
  int? mySpeed,
  Gender myGender = Gender.unset,
  Gender opponentGender = Gender.unset,
}) {
  switch (abilityName) {
    // --- Stat modifiers (attack) ---
    case 'Huge Power':
    case 'Pure Power':
      return const AbilityEffect(
        statModifiers: AbilityStatModifiers(attack: kDoubleStatBoost));
    case 'Gorilla Tactics':
      return const AbilityEffect(
        statModifiers: AbilityStatModifiers(attack: kMajorStatBoost));
    case 'Hustle':
      return move != null && move.category == MoveCategory.physical
          ? const AbilityEffect(
              statModifiers: AbilityStatModifiers(attack: kMajorStatBoost))
          : _defaultEffect;

    // --- Normalize: 1.2x to moves Normalize actually retyped. The
    // retype itself happens in move_transform's _applySkin. Showdown
    // excludes the "noTypeChange" list (Weather Ball / Tera Blast /
    // Judgment / etc.) from the boost even when the resolved type
    // ends up Normal anyway, and ALSO excludes Max moves
    // (gen789.ts: `if (!move.isMax && hasAteAbilityTypeChange)`).
    case 'Normalize':
      const noTypeChange = {
        'Revelation Dance', 'Judgment', 'Nature Power', 'Techno Blast',
        'Multi-Attack', 'Natural Gift', 'Weather Ball', 'Terrain Pulse',
        'Struggle',
      };
      if (move == null || move.type != PokemonType.normal) return _defaultEffect;
      if (noTypeChange.contains(move.name)) return _defaultEffect;
      if (move.moveClass == MoveClass.maxMove) return _defaultEffect;
      return const AbilityEffect(powerModifier: kMinorPowerBoost);

    // --- Tough Claws: contact OR Z-contact ---
    case 'Tough Claws':
      return move != null && move.hasTag(MoveTags.contact)
          ? const AbilityEffect(powerModifier: kMediumPowerBoost)
          : _defaultEffect;

    // --- Tag-based power modifiers (table-driven) ---
    case 'Iron Fist':
    case 'Reckless':
    case 'Strong Jaw':
    case 'Mega Launcher':
    case 'Sharpness':
      final tagBoost = _tagPowerBoosts[abilityName];
      if (tagBoost != null && move != null && move.hasTag(tagBoost.$1)) {
        return AbilityEffect(powerModifier: tagBoost.$2);
      }
      return _defaultEffect;
    case 'Technician':
      final techPower = originalBasePower ?? move?.power ?? 0;
      return move != null && techPower <= kTechnicianMaxPower
          ? const AbilityEffect(powerModifier: kMajorPowerBoost)
          : _defaultEffect;

    // --- STAB override ---
    case 'Adaptability':
      return const AbilityEffect(stabOverride: kAdaptabilityStab);

    // --- Force STAB on all moves (type changes to match move) ---
    case 'Protean':
    case 'Libero':
      return const AbilityEffect(forceStab: true);

    // --- Weather override (applies Sun without changing actual weather) ---
    case 'Mega Sol':
      return (weather != Weather.sun && weather != Weather.harshSun)
          ? const AbilityEffect(weatherOverride: Weather.sun)
          : _defaultEffect;

    // --- Type-based stat modifiers ---
    // Showdown gen789.ts routes Steelworker / Dragon's Maw / Rocky
    // Payload / Transistor through atMods (×1.5 on the offensive
    // stat, ×1.3 for gen-9 Transistor), not bpMods. Steely Spirit
    // stays in bpMods (Showdown's `bpMods.push(6144)` together with
    // Strong Jaw / Mega Launcher / etc.). Set both atk and spa stat
    // slots so the move's category picks the relevant one.
    case 'Steelworker':
    case 'Transistor':
    case "Dragon's Maw":
    case 'Rocky Payload':
    case 'Fire Mane':
      final typeBoost = _typePowerBoosts[abilityName];
      if (typeBoost != null && move != null && move.type == typeBoost.$1) {
        return AbilityEffect(
          statModifiers: AbilityStatModifiers(
            attack: typeBoost.$2, spAttack: typeBoost.$2));
      }
      return _defaultEffect;
    case 'Steely Spirit':
      final tb = _typePowerBoosts[abilityName];
      if (tb != null && move != null && move.type == tb.$1) {
        return AbilityEffect(powerModifier: tb.$2);
      }
      return _defaultEffect;

    // --- Weather/Terrain stat modifiers ---
    case 'Solar Power':
      return (weather == Weather.sun || weather == Weather.harshSun)
          ? const AbilityEffect(
              statModifiers: AbilityStatModifiers(spAttack: kMajorStatBoost))
          : _defaultEffect;
    case 'Sand Force':
      return (weather == Weather.sandstorm && move != null &&
              (move.type == PokemonType.ground ||
               move.type == PokemonType.rock ||
               move.type == PokemonType.steel))
          ? const AbilityEffect(powerModifier: kMediumPowerBoost)
          : _defaultEffect;
    case 'Orichalcum Pulse':
      return (weather == Weather.sun || weather == Weather.harshSun)
          ? const AbilityEffect(
              statModifiers: AbilityStatModifiers(attack: kParadoxStatBoost))
          : _defaultEffect;
    case 'Hadron Engine':
      return terrain == Terrain.electric
          ? const AbilityEffect(
              statModifiers: AbilityStatModifiers(spAttack: kParadoxStatBoost))
          : _defaultEffect;
    case 'Flower Gift':
      return (weather == Weather.sun || weather == Weather.harshSun)
          ? const AbilityEffect(
              statModifiers: AbilityStatModifiers(attack: kMajorStatBoost, spDefense: kMajorStatBoost))
          : _defaultEffect;

    // --- Protosynthesis / Quark Drive ---
    case 'Protosynthesis':
      final protoActive = (weather == Weather.sun || weather == Weather.harshSun)
          || heldItem == 'booster-energy';
      return protoActive && actualStats != null
          ? AbilityEffect(statModifiers: _boostHighestStat(actualStats))
          : _defaultEffect;
    case 'Quark Drive':
      final quarkActive = terrain == Terrain.electric
          || heldItem == 'booster-energy';
      return quarkActive && actualStats != null
          ? AbilityEffect(statModifiers: _boostHighestStat(actualStats))
          : _defaultEffect;

    // --- HP conditional pinch abilities (table-driven) ---
    case 'Blaze':
    case 'Overgrow':
    case 'Torrent':
    case 'Swarm':
      // Showdown gen789.ts routes pinch abilities through atMods
      // (×1.5 on the offensive stat), not bpMods. We need both
      // attack and spAttack at 1.5 because the boost should apply
      // whether the move is physical (Liquidation) or special
      // (Surf) — the move's category picks the relevant slot in
      // the atMods chain.
      final pinchType = _pinchAbilityTypes[abilityName];
      return (pinchType != null && hpAtOrBelowThird(hpPercent) &&
              move != null && move.type == pinchType)
          ? const AbilityEffect(
              statModifiers: AbilityStatModifiers(
                attack: kMajorStatBoost,
                spAttack: kMajorStatBoost))
          : _defaultEffect;

    // --- Other power modifiers ---
    case 'Water Bubble':
      // Water Bubble (attacker side): Showdown routes the ×2 boost
      // through atMods (8192/4096), not bpMods. atMods rounds with
      // pokeRound once after compounding, so chain interactions
      // (Choice Band, Life Orb, …) come out matching @smogon/calc.
      // Set both stat slots so move category picks the right one.
      return move != null && move.type == PokemonType.water
          ? const AbilityEffect(
              statModifiers: AbilityStatModifiers(
                attack: kDoublePower, spAttack: kDoublePower))
          : _defaultEffect;
    case 'Punk Rock':
      return move != null && move.hasTag(MoveTags.sound)
          ? const AbilityEffect(powerModifier: kMediumPowerBoost)
          : _defaultEffect;
    case 'Sheer Force':
      return move != null && move.hasTag(MoveTags.hasSecondary)
          ? const AbilityEffect(powerModifier: kMediumPowerBoost)
          : _defaultEffect;

    // --- Parental Bond (Mega Kangaskhan) ---
    // Handled in move_transform via `parentalBond`/`parentalBondFixed` tags.
    case 'Parental Bond':
      return _defaultEffect;

    // --- Sniper ---
    // Showdown applies Sniper as a ×1.5 entry in the finalMods chain
    // (rather than bumping the crit multiplier to 2.25 in baseDmg).
    // Damage_calculator now routes the +50 % through finalMods so the
    // rounding order matches @smogon/calc bit-for-bit.
    case 'Sniper':
      return _defaultEffect;

    // --- Status conditional ---
    case 'Guts':
      return status != StatusCondition.none
          ? const AbilityEffect(
              statModifiers: AbilityStatModifiers(attack: kMajorStatBoost))
          : _defaultEffect;
    case 'Toxic Boost':
      // Showdown routes Toxic Boost through bpMods (base power for
      // physical moves while the user is poisoned), not through the
      // Atk stat chain. Match the rounding order bit-for-bit.
      //
      // Pokémon Champions 1.3.0 (2026-12-02) doubles the power: the ROM
      // ability text (champout rom-txt/usa tokuseiinfo_syn
      // TOKUSEIINFO_SYN_137) reads "Doubles the power of the Pokémon's
      // physical moves if the Pokémon is poisoned or badly poisoned",
      // while the main series (and @smogon/calc) use ×1.5. This
      // calculator targets Champions, so ×2.
      return (move != null &&
              move.category == MoveCategory.physical &&
              (status == StatusCondition.poison ||
               status == StatusCondition.badlyPoisoned))
          ? const AbilityEffect(powerModifier: kDoublePower)
          : _defaultEffect;
    case 'Flare Boost':
      // Flare Boost: bpMods ×1.5 for special moves while burned.
      return (move != null &&
              move.category == MoveCategory.special &&
              status == StatusCondition.burn)
          ? const AbilityEffect(powerModifier: kMajorPowerBoost)
          : _defaultEffect;

    // --- HP conditional (stat reduction) ---
    case 'Defeatist':
      return hpPercent <= kDefeatistHpThreshold
          ? const AbilityEffect(
              statModifiers: AbilityStatModifiers(attack: kHalfStat, spAttack: kHalfStat))
          : _defaultEffect;

    // --- Speed conditional ---
    case 'Analytic':
      // Showdown activates Analytic when the user moves last, i.e.
      // attacker.stats.spe <= defender.stats.spe after every speed
      // modifier (paralysis, Choice Scarf, Iron Ball, Tailwind,
      // weather/terrain abilities like Chlorophyll / Swift Swim /
      // Sand Rush / Slush Rush / Surge Surfer, Quick Feet, Unburden).
      // mySpeed / opponentSpeed are the effective speeds produced by
      // BattleFacade.calcSpeed, which already folds all of those in.
      // We fall back to actualStats.speed only if the caller didn't
      // supply mySpeed (no item/status/etc. modifiers).
      final mineForAnalytic = mySpeed ?? actualStats?.speed;
      if (mineForAnalytic != null && opponentSpeed != null &&
          mineForAnalytic <= opponentSpeed) {
        return const AbilityEffect(powerModifier: kMediumPowerBoost);
      }
      return _defaultEffect;

    // --- Rivalry variants ---
    case 'Rivalry Same':
      return const AbilityEffect(powerModifier: kRivalrySameGender);
    case 'Rivalry Opposite':
      return const AbilityEffect(powerModifier: kRivalryOppositeGender);
    case 'Rivalry None':
      return _defaultEffect;

    // --- Slow Start (Regigigas) ---
    // For the first 5 turns after entering battle ('Slow Start Active'),
    // Attack and Speed are halved; once 5 turns pass ('Slow Start Ended')
    // there is no effect. The Attack mod rides the category-picked stat
    // slot, so it only touches physical moves — matching @smogon/calc's
    // atMod-2048 gate on `move.category === 'Physical'`. Speed feeds the
    // speed calculator via getSpeedAbilityModifier.
    case 'Slow Start Active':
      return const AbilityEffect(
        statModifiers: AbilityStatModifiers(
          attack: kHalfStat, speed: kHalfStat));
    case 'Slow Start Ended':
      return _defaultEffect;

    // --- Stakeout (Yungoos line, Tarountula line, …) ---
    // Doubles the offensive stat against a target that switched in
    // this turn. Doubles BOTH attack and spAttack so it applies to
    // physical and special moves alike — matches @smogon/calc's
    // atMod-8192 (no move-category gate).
    case 'Stakeout Active':
      return const AbilityEffect(
        statModifiers: AbilityStatModifiers(
          attack: kDoubleStatBoost, spAttack: kDoubleStatBoost));
    case 'Stakeout Inactive':
      return _defaultEffect;

    // --- Flash Fire (Heatran, Arcanine, Chandelure, …) ---
    // Two states like Stakeout: 'Flash Fire Active' once the user has
    // absorbed a Fire move, 'Flash Fire Inactive' before. Active gives
    // the user's own Fire moves ×1.5 on the offensive stat — Showdown
    // keeps it in the `flashfire` volatile's onModifyAtk / onModifySpA
    // (@smogon/calc: atMods 6144), so it rides the stat, not the BP.
    // Both states keep the Fire immunity (see `isAbilityTypeImmune`).
    case 'Flash Fire Active':
      if (move != null && move.type == PokemonType.fire) {
        return const AbilityEffect(
          statModifiers: AbilityStatModifiers(
            attack: kMajorStatBoost, spAttack: kMajorStatBoost));
      }
      return _defaultEffect;
    case 'Flash Fire Inactive':
      return _defaultEffect;

    // --- Speed stat modifiers ---
    case 'Swift Swim':
      return (weather == Weather.rain || weather == Weather.heavyRain)
          ? const AbilityEffect(statModifiers: AbilityStatModifiers(speed: kWeatherSpeedBoost))
          : _defaultEffect;
    case 'Chlorophyll':
      return (weather == Weather.sun || weather == Weather.harshSun)
          ? const AbilityEffect(statModifiers: AbilityStatModifiers(speed: kWeatherSpeedBoost))
          : _defaultEffect;
    case 'Sand Rush':
      return weather == Weather.sandstorm
          ? const AbilityEffect(statModifiers: AbilityStatModifiers(speed: kWeatherSpeedBoost))
          : _defaultEffect;
    case 'Slush Rush':
      return weather == Weather.snow
          ? const AbilityEffect(statModifiers: AbilityStatModifiers(speed: kWeatherSpeedBoost))
          : _defaultEffect;
    case 'Surge Surfer':
      return terrain == Terrain.electric
          ? const AbilityEffect(statModifiers: AbilityStatModifiers(speed: kWeatherSpeedBoost))
          : _defaultEffect;
    case 'Quick Feet':
      return status != StatusCondition.none
          ? const AbilityEffect(statModifiers: AbilityStatModifiers(speed: kQuickFeetSpeed))
          : _defaultEffect;
    case 'Unburden':
      return heldItem == null
          ? const AbilityEffect(statModifiers: AbilityStatModifiers(speed: kDoubleStatBoost))
          : _defaultEffect;

    // --- Supreme Overlord (총대장): +10% per fainted ally ---
    case 'Supreme Overlord 0': return _defaultEffect;
    // 4096 + 410 per fallen ally, not a flat +0.1 (Showdown chainModify).
    case 'Supreme Overlord 1': return AbilityEffect(powerModifier: supremeOverlordMultiplier(1));
    case 'Supreme Overlord 2': return AbilityEffect(powerModifier: supremeOverlordMultiplier(2));
    case 'Supreme Overlord 3': return AbilityEffect(powerModifier: supremeOverlordMultiplier(3));
    case 'Supreme Overlord 4': return AbilityEffect(powerModifier: supremeOverlordMultiplier(4));
    case 'Supreme Overlord 5': return AbilityEffect(powerModifier: supremeOverlordMultiplier(5));

    // --- Aura abilities (Fairy Aura / Dark Aura) ---
    // Aura is a field effect handled entirely by getAuraEffect (in
    // aura_effects.dart) — it covers the attacker's own aura, the
    // opponent's, ally toggles, and Aura Break in one place, for both
    // the damage calc and 결정력. Returning a powerModifier here too
    // would double-count it.
    case 'Fairy Aura':
    case 'Dark Aura':
      return _defaultEffect;

    default:
      return _defaultEffect;
  }
}

/// Defensive ability effect on bulk calculation.
class DefensiveAbilityEffect {
  final double defModifier;
  final double spdModifier;

  const DefensiveAbilityEffect({
    this.defModifier = 1.0,
    this.spdModifier = 1.0,
  });
}

const _defaultDefensiveEffect = DefensiveAbilityEffect();

/// Returns the defensive effect of [abilityName] on bulk.
///
/// - Fur Coat: Def x2
/// - Ice Scales: SpDef x2 (special damage halved)
/// - Fluffy: Def x2 (physical damage halved, fire weakness separate)
/// - Marvel Scale: Def x1.5 when statused
DefensiveAbilityEffect getDefensiveAbilityEffect(String abilityName, {
  StatusCondition status = StatusCondition.none,
  Weather weather = Weather.none,
  Terrain terrain = Terrain.none,
  String? heldItem,
  Stats? actualStats,
}) {
  switch (abilityName) {
    case 'Fur Coat':
      return const DefensiveAbilityEffect(defModifier: 2.0);
    // Ice Scales: handled in getDefensiveAbilityDamageMultiplier (special damage x0.5)
    // Fluffy: handled in getDefensiveAbilityDamageMultiplier (contact-dependent)
    case 'Marvel Scale':
      return status != StatusCondition.none
          ? const DefensiveAbilityEffect(defModifier: 1.5)
          : _defaultDefensiveEffect;
    case 'Flower Gift':
      return (weather == Weather.sun || weather == Weather.harshSun)
          ? const DefensiveAbilityEffect(spdModifier: 1.5)
          : _defaultDefensiveEffect;
    case 'Grass Pelt':
      return terrain == Terrain.grassy
          ? const DefensiveAbilityEffect(defModifier: 1.5)
          : _defaultDefensiveEffect;
    case 'Protosynthesis':
      if ((weather == Weather.sun || weather == Weather.harshSun || heldItem == 'booster-energy') && actualStats != null) {
        final boost = _boostHighestStat(actualStats);
        return DefensiveAbilityEffect(defModifier: boost.defense, spdModifier: boost.spDefense);
      }
      return _defaultDefensiveEffect;
    case 'Quark Drive':
      if ((terrain == Terrain.electric || heldItem == 'booster-energy') && actualStats != null) {
        final boost = _boostHighestStat(actualStats);
        return DefensiveAbilityEffect(defModifier: boost.defense, spdModifier: boost.spDefense);
      }
      return _defaultDefensiveEffect;
    default:
      return _defaultDefensiveEffect;
  }
}

/// Returns a damage multiplier for the defender's ability based on the
/// incoming move's type and tags.
///
/// This handles type-specific damage reduction/increase that can't be
/// expressed as simple def/spd stat modifiers.
double getDefensiveAbilityDamageMultiplier(String abilityName, {
  required Move move,
}) {
  // Showdown routes defender abilities into TWO buckets:
  //   * atMods (halve the attacker's Atk pre-formula): Thick Fat,
  //     Heatproof, Water Bubble (vs Fire), Purifying Salt (vs Ghost),
  //     Dry Skin (×1.25 from Fire). Use [getDefenderAtModMultiplier].
  //   * finalMods (multiply the damage value post-formula): Ice Scales,
  //     Fluffy, Punk Rock, Multiscale, Solid Rock / Filter / Prism
  //     Armor, etc. This function only returns those — the atMods set
  //     short-circuit to 1.0 here so the same input isn't applied
  //     twice.
  final moveType = move.type;
  switch (abilityName) {
    case 'Ice Scales':
      return move.category == MoveCategory.special ? 0.5 : 1.0;
    case 'Fluffy':
      // Fire ×2 and contact ×0.5 apply INDEPENDENTLY — a Fire-type
      // contact move (Fire Punch, Flare Blitz, Flame Charge, …)
      // lands the two modifiers together and comes out at ×1.0.
      // The previous early-return on Fire skipped the contact halving
      // and left those moves at ×2.
      double m = 1.0;
      if (moveType == PokemonType.fire) m *= 2.0;
      if (move.hasTag(MoveTags.contact)) m *= 0.5;
      return m;
    case 'Aura Guard':
      // Mega Lucario Z's signature (Champions M-C). Halves contact
      // damage with no type clause — unlike Fluffy, which pairs the
      // same halving with a Fire ×2. Long Reach strips the contact
      // tag upstream, so a move made non-contact lands in full.
      return move.hasTag(MoveTags.contact) ? 0.5 : 1.0;
    case 'Punk Rock':
      return move.hasTag(MoveTags.sound) ? 0.5 : 1.0;
    default:
      return 1.0;
  }
}

/// Defender abilities that Showdown applies in the attacker's atMods
/// chain (so they halve / boost the Atk stat *before* the base damage
/// formula, not the damage value after). Returns 1.0 for any ability
/// that should be handled in [getDefensiveAbilityDamageMultiplier]
/// instead.
double getDefenderAtModMultiplier(String? abilityName, {required Move move}) {
  if (abilityName == null) return 1.0;
  final moveType = move.type;
  switch (abilityName) {
    case 'Thick Fat':
      return (moveType == PokemonType.fire || moveType == PokemonType.ice)
          ? 0.5
          : 1.0;
    case 'Heatproof':
      return moveType == PokemonType.fire ? 0.5 : 1.0;
    case 'Water Bubble':
      return moveType == PokemonType.fire ? 0.5 : 1.0;
    case 'Purifying Salt':
      return moveType == PokemonType.ghost ? 0.5 : 1.0;
    // Dry Skin is now routed through bpMods in damage_calculator
    // (Showdown gen789.ts: `bpMods.push(5120)` when Fire). Leaving
    // it here too would double-apply.
    default:
      return 1.0;
  }
}

/// Returns true if [abilityName] grants immunity to a specific [move]
/// based on move tags (ball, sound, powder).
bool isAbilityMoveImmune(String abilityName, Move move) {
  switch (abilityName) {
    case 'Bulletproof':
      return move.hasTag(MoveTags.ball);
    case 'Soundproof':
      return move.hasTag(MoveTags.sound);
    case 'Overcoat':
      return move.hasTag(MoveTags.powder);
    default:
      return false;
  }
}

/// Returns true if [abilityName] grants immunity to [moveType].
bool isAbilityTypeImmune(String abilityName, PokemonType moveType) {
  const immunities = {
    'Volt Absorb': PokemonType.electric,
    'Lightning Rod': PokemonType.electric,
    'Motor Drive': PokemonType.electric,
    'Water Absorb': PokemonType.water,
    'Storm Drain': PokemonType.water,
    'Dry Skin': PokemonType.water,
    // Both Flash Fire states absorb Fire; the bare key stays for
    // sessions / pastes saved before the split.
    'Flash Fire': PokemonType.fire,
    'Flash Fire Inactive': PokemonType.fire,
    'Flash Fire Active': PokemonType.fire,
    'Well-Baked Body': PokemonType.fire,
    'Sap Sipper': PokemonType.grass,
    'Earth Eater': PokemonType.ground,
    // Levitate is handled by isGrounded check, not here
  };
  return immunities[abilityName] == moveType;
}

/// Defensive type-effectiveness for the dex chart and search filter:
/// pure type matchup adjusted by the defender's ability. Only handles
/// abilities whose result fits cleanly into the chart buckets
/// (4/2/1/0.5/0.25/0×) — type-agnostic multipliers (Solid Rock,
/// Filter, Prism Armor, Multiscale) and awkward multipliers (Dry Skin
/// Fire ×1.25) are intentionally not applied here.
///
/// Effects:
///   * Levitate → Ground 0×
///   * `isAbilityTypeImmune` table (Volt Absorb / Flash Fire / Water
///     Absorb / Dry Skin (water) / Sap Sipper / Earth Eater / etc.) → 0×
///   * Wonder Guard → 0× for any non-super-effective matchup
///   * Thick Fat → Fire / Ice ×0.5
///   * Heatproof, Water Bubble → Fire ×0.5
///   * Purifying Salt → Ghost ×0.5
///   * Fluffy → Fire ×2
///
/// Returns the same value as the pure type chart when [ability] is
/// null or doesn't change the result.
double abilityAdjustedDefensiveMultiplier(
  PokemonType attackType,
  PokemonType type1,
  PokemonType? type2, {
  String? ability,
}) {
  // 1) Ability-granted immunities (always 0×, takes precedence over
  // anything else).
  if (ability != null) {
    if (isAbilityTypeImmune(ability, attackType)) return 0.0;
    if (ability == 'Levitate' && attackType == PokemonType.ground) return 0.0;
    // Eelevate (Mega Eelektross): same Ground immunity as Levitate
    // for damage-calc purposes.
    if (ability == 'Eelevate' && attackType == PokemonType.ground) return 0.0;
  }

  // 2) Pure type chart, including type immunities (Ghost vs Normal, etc.).
  double mult;
  if (hasTypeImmunity(attackType, type1, type2)) {
    mult = 0.0;
  } else {
    mult = getCombinedEffectiveness(attackType, type1, type2);
  }

  // 3) Wonder Guard: only super-effective hits land.
  if (ability == 'Wonder Guard') {
    if (mult < 2.0) return 0.0;
    return mult;
  }

  if (mult == 0.0) return 0.0;

  // 4) Ability damage modifiers that map cleanly to chart buckets.
  if (ability != null) {
    switch (ability) {
      case 'Thick Fat':
        if (attackType == PokemonType.fire ||
            attackType == PokemonType.ice) {
          mult *= 0.5;
        }
      case 'Heatproof':
      case 'Water Bubble':
        if (attackType == PokemonType.fire) mult *= 0.5;
      case 'Purifying Salt':
        if (attackType == PokemonType.ghost) mult *= 0.5;
      case 'Fluffy':
        if (attackType == PokemonType.fire) mult *= 2.0;
    }
  }
  return mult;
}

/// Returns the speed modifier from [abilityName] given battle conditions.
///
/// Convenience wrapper around [getAbilityEffect] that extracts the speed
/// stat modifier.
double getSpeedAbilityModifier(String abilityName, {
  Weather weather = Weather.none,
  Terrain terrain = Terrain.none,
  StatusCondition status = StatusCondition.none,
  String? heldItem,
  Stats? actualStats,
}) {
  return getAbilityEffect(abilityName,
    weather: weather, terrain: terrain, status: status, heldItem: heldItem,
    actualStats: actualStats,
  ).statModifiers.speed;
}

/// Multi-hit moves (used by Parental Bond check and Dynamax power table).
const multiHitMoves = {
  'Bullet Seed', 'Icicle Spear', 'Rock Blast', 'Pin Missile', 'Tail Slap',
  'Scale Shot', 'Population Bomb', 'Bone Rush', 'Arm Thrust', 'Barrage',
  'Comet Punch', 'Double Slap', 'Fury Attack', 'Fury Swipes', 'Spike Cannon',
  'Water Shuriken', 'Triple Axel', 'Triple Kick', 'Triple Dive',
  'Surging Strikes', 'Double Hit', 'Double Iron Bash', 'Dragon Darts',
  'Dual Wingbeat', 'Twineedle',
};

bool _isMultiHit(Move move) => multiHitMoves.contains(move.name);

// ====== Parental Bond (Mega Kangaskhan) ======

/// Charge-turn moves — strike only once with Parental Bond.
/// (Recharge moves like Hyper Beam DO strike twice — not listed here.)
const Set<String> _parentalBondChargeMoves = {
  'Fly', 'Dig', 'Dive', 'Bounce',
  'Shadow Force', 'Phantom Force',
  'Solar Beam', 'Solar Blade',
  'Sky Attack', 'Skull Bash', 'Razor Wind',
  'Ice Burn', 'Freeze Shock',
  'Geomancy', 'Meteor Beam', 'Electro Shot',
};

/// Other moves that are excluded from Parental Bond.
const Set<String> _parentalBondOtherExclusions = {
  // Self-KO / explosion
  'Self-Destruct', 'Explosion', 'Mind Blown', 'Misty Explosion',
  // Locked-in / special
  'Fling', 'Final Gambit', 'Uproar', 'Rollout', 'Ice Ball', 'Endeavor', 'Present',
};

/// Returns true if Parental Bond should transform this move into a 2-hit move.
///
/// Exclusions per Bulbapedia:
/// - Already multi-hit moves
/// - Status moves
/// - Z-Moves, Max Moves (Gigantamax/Dynamax moves)
/// - OHKO moves
/// - Charge-turn moves (Fly, Solar Beam, etc.)
/// - Self-destruct moves
/// - Named exceptions (Fling, Uproar, Rollout, etc.)
bool isParentalBondEligible(Move move) {
  if (move.category == MoveCategory.status) return false;
  if (move.isMultiHit || _isMultiHit(move)) return false;
  if (move.moveClass != MoveClass.normal) return false; // Z/Max moves
  if (move.hasTag(MoveTags.ohko)) return false;
  if (_parentalBondChargeMoves.contains(move.name)) return false;
  if (_parentalBondOtherExclusions.contains(move.name)) return false;
  return true;
}

/// Returns true if Parental Bond's 2nd hit should deal full damage (rather than 0.25×).
/// Fixed-damage moves (Seismic Toss, Night Shade, Super Fang, Nature's Madness) hit twice at full value.
bool isParentalBondFixedFullPower(Move move) {
  return move.hasTag(MoveTags.fixedLevel) ||
      move.hasTag(MoveTags.fixedHalfHp) ||
      move.hasTag(MoveTags.fixedThreeQuarterHp) ||
      move.hasTag(MoveTags.fixed20) ||
      move.hasTag(MoveTags.fixed40);
}

AbilityStatModifiers _boostHighestStat(Stats stats) {
  // Compare attack, defense, spAttack, spDefense, speed (not HP)
  final values = {
    'attack': stats.attack,
    'defense': stats.defense,
    'spAttack': stats.spAttack,
    'spDefense': stats.spDefense,
    'speed': stats.speed,
  };

  final highest = values.entries.reduce((a, b) => a.value >= b.value ? a : b).key;

  // Speed gets kParadoxSpeedBoost, others get kParadoxStatBoost
  switch (highest) {
    case 'attack':
      return const AbilityStatModifiers(attack: kParadoxStatBoost);
    case 'defense':
      return const AbilityStatModifiers(defense: kParadoxStatBoost);
    case 'spAttack':
      return const AbilityStatModifiers(spAttack: kParadoxStatBoost);
    case 'spDefense':
      return const AbilityStatModifiers(spDefense: kParadoxStatBoost);
    case 'speed':
      return const AbilityStatModifiers(speed: kParadoxSpeedBoost);
    default:
      return const AbilityStatModifiers();
  }
}

// ====== Mold Breaker ======

/// Abilities that act as Mold Breaker (ignore defender's ignorable abilities).
const Set<String> moldBreakerAbilities = {
  'Mold Breaker',
  'Teravolt',
  'Turboblaze',
};

/// Returns true if [abilityName] is a Mold Breaker variant.
bool isMoldBreaker(String? abilityName) {
  return abilityName != null && moldBreakerAbilities.contains(abilityName);
}

// ====== Neutralizing Gas (화학변화가스) ======

/// Returns true if Neutralizing Gas is active on either side.
bool hasNeutralizingGas(String? attackerAbility, String? defenderAbility) {
  return attackerAbility == 'Neutralizing Gas' ||
      defenderAbility == 'Neutralizing Gas';
}

/// Abilities that prevent critical hits against the holder.
const _critImmunityAbilities = {'Shell Armor', 'Battle Armor'};

/// Returns true if [ability] prevents critical hits.
bool isCritImmune(String? ability) =>
    ability != null && _critImmunityAbilities.contains(ability);

/// Returns the effective ability considering Neutralizing Gas.
///
/// If either side has Neutralizing Gas, all other abilities are suppressed.
/// Neutralizing Gas itself is also not treated as having any other effect.
String? resolveAbilityWithGas({
  required String? ability,
  required String? attackerAbility,
  required String? defenderAbility,
}) {
  if (!hasNeutralizingGas(attackerAbility, defenderAbility)) return ability;
  // Neutralizing Gas suppresses everything, including itself
  return null;
}

/// Abilities that are ignored by Mold Breaker during damage calculation.
/// This covers immunities, damage reduction, and defensive stat boosts.
const Set<String> ignorableAbilities = {
  // Type immunities
  'Levitate', 'Eelevate', 'Flash Fire', 'Flash Fire Inactive',
  'Flash Fire Active', 'Lightning Rod', 'Motor Drive',
  'Volt Absorb', 'Water Absorb', 'Sap Sipper', 'Storm Drain',
  'Dry Skin', 'Wonder Guard',
  // Move-based immunities
  'Soundproof', 'Bulletproof', 'Overcoat',
  // Damage reduction
  'Filter', 'Solid Rock',
  // Prism Armor, Shadow Shield, Full Metal Body: NOT ignorable (legendary exclusive)
  'Multiscale',
  'Fur Coat', 'Ice Scales', 'Fluffy', 'Aura Guard',
  'Thick Fat', 'Heatproof', 'Water Bubble', 'Purifying Salt',
  'Punk Rock',
  'Friend Guard',
  // Type immunities (missing from original list)
  'Earth Eater', 'Well-Baked Body',
  // Defensive stat boosts
  'Marvel Scale', 'Flower Gift', 'Grass Pelt',
  // Crit/accuracy (less relevant but ignorable)
  'Battle Armor', 'Shell Armor',
  'Sand Veil', 'Snow Cloak',
  // Stat protection
  'Clear Body', 'White Smoke',
  // Full Metal Body: NOT ignorable (legendary exclusive, see above)
  'Hyper Cutter', 'Big Pecks',
  // Damage nullification
  'Tera Shell', 'Ice Face', 'Disguise Disguised', 'Disguise Busted',
  // Other
  'Sturdy', 'Unaware', 'Wonder Skin',
  'Shield Dust', 'Damp',
};

/// Returns true if [defenderAbility] should be ignored because
/// the attacker has a Mold Breaker variant ability.
bool shouldIgnoreAbility(String? attackerAbility, String? defenderAbility) {
  if (defenderAbility == null) return false;
  if (!isMoldBreaker(attackerAbility)) return false;
  return ignorableAbilities.contains(defenderAbility);
}

// ====== Unaware (천진) ======

/// Returns the effective offensive rank considering Unaware and critical hits.
///
/// - Unaware (defender): resets attacker's offensive ranks to 0.
/// - Critical hit: clamps negative offensive ranks to 0.
/// - Mold Breaker on attacker ignores defender's Unaware.
Rank getEffectiveOffensiveRank({
  required Rank rank,
  required OffensiveStat offensiveStat,
  required bool isCritical,
  String? attackerAbility,
  String? defenderAbility,
}) {
  var r = rank;

  // Unaware: defender ignores attacker's offensive rank changes.
  // Zero whichever rank is being used offensively — for normal moves
  // that's attack/spAttack, but Body Press uses the attacker's
  // Defense as the offensive stat (and Photon Geyser variants need
  // both attack and spAttack zeroed). Defender's own defense rank
  // is handled separately by getEffectiveDefensiveRank.
  if (defenderAbility == 'Unaware' &&
      !shouldIgnoreAbility(attackerAbility, defenderAbility)) {
    final usesAtk = offensiveStat == OffensiveStat.attack ||
        offensiveStat == OffensiveStat.higherAttack;
    final usesSpa = offensiveStat == OffensiveStat.spAttack ||
        offensiveStat == OffensiveStat.higherAttack;
    final usesDef = offensiveStat == OffensiveStat.defense;
    r = Rank(
      attack: usesAtk ? 0 : r.attack,
      defense: usesDef ? 0 : r.defense,
      spAttack: usesSpa ? 0 : r.spAttack,
      spDefense: r.spDefense,
      speed: r.speed,
    );
  }

  // Critical hit: clamp negative offensive rank to 0
  if (isCritical) {
    r = Rank(
      attack: (offensiveStat == OffensiveStat.attack || offensiveStat == OffensiveStat.higherAttack)
          ? math.max(0, r.attack) : r.attack,
      defense: offensiveStat == OffensiveStat.defense
          ? math.max(0, r.defense) : r.defense,
      spAttack: (offensiveStat == OffensiveStat.spAttack || offensiveStat == OffensiveStat.higherAttack)
          ? math.max(0, r.spAttack) : r.spAttack,
      spDefense: r.spDefense,
      speed: r.speed,
    );
  }

  return r;
}

/// Returns the effective defensive rank considering Unaware and critical hits.
///
/// - Unaware (attacker): resets defender's defensive ranks to 0.
/// - Critical hit: clamps positive defensive ranks to 0.
Rank getEffectiveDefensiveRank({
  required Rank rank,
  required bool isCritical,
  String? attackerAbility,
  String? defenderAbility,
  bool ignoreDefRank = false,
}) {
  var r = rank;

  // Unaware: attacker ignores defender's defensive rank changes
  if (attackerAbility == 'Unaware') {
    r = Rank(
      attack: r.attack, defense: 0,
      spAttack: r.spAttack, spDefense: 0,
      speed: r.speed,
    );
  }

  // Sacred Sword / Chip Away / Darkest Lariat: ignore ALL defense rank changes
  // (both positive and negative)
  if (ignoreDefRank) {
    r = Rank(
      attack: r.attack,
      defense: 0,
      spAttack: r.spAttack,
      spDefense: 0,
      speed: r.speed,
    );
  }

  // Critical hit: only clamp POSITIVE defense ranks to 0 (negative still counted)
  if (isCritical) {
    r = Rank(
      attack: r.attack,
      defense: math.min(0, r.defense),
      spAttack: r.spAttack,
      spDefense: math.min(0, r.spDefense),
      speed: r.speed,
    );
  }

  return r;
}

// ====== Damage-phase ability modifiers ======

/// Returns a damage multiplier for defender abilities that activate
/// based on type effectiveness or HP conditions.
/// These are separate from bulk (stat) modifiers.
({double multiplier, String? note}) getDefensiveAbilityDamageModifier({
  required String? defenderAbility,
  required double effectiveness,
  required double defenderHpPercent,
  required bool moldBreaks,
}) {
  if (defenderAbility == null || moldBreaks) return (multiplier: 1.0, note: null);

  // Filter / Solid Rock / Prism Armor: super effective x0.75
  if (effectiveness > 1.0) {
    if (defenderAbility == 'Filter' || defenderAbility == 'Solid Rock' ||
        defenderAbility == 'Prism Armor') {
      return (multiplier: 0.75, note: 'ability:$defenderAbility:×0.75');
    }
  }

  // Multiscale / Shadow Shield: full HP x0.5
  if (defenderHpPercent >= 100) {
    if (defenderAbility == 'Multiscale' || defenderAbility == 'Shadow Shield') {
      return (multiplier: 0.5, note: 'ability:$defenderAbility:×0.5');
    }
  }

  return (multiplier: 1.0, note: null);
}

/// Returns a damage multiplier for attacker abilities that activate
/// based on type effectiveness.
({double multiplier, String? note}) getOffensiveAbilityDamageModifier({
  required String? attackerAbility,
  required double effectiveness,
}) {
  if (attackerAbility == null) return (multiplier: 1.0, note: null);

  // Tinted Lens: not very effective x2
  if (effectiveness < 1.0 && attackerAbility == 'Tinted Lens') {
    return (multiplier: 2.0, note: 'ability:Tinted Lens:×2.0');
  }

  // Neuroforce: super effective x1.2 (5120/4096)
  if (effectiveness > 1.0 && attackerAbility == 'Neuroforce') {
    return (multiplier: 5120 / 4096, note: 'ability:Neuroforce:×1.2');
  }

  return (multiplier: 1.0, note: null);
}

// ====== Ability-based type changes ======

/// Returns the effective types for a Pokemon considering ability-based
/// type changes (e.g. Forecast, Protean).
///
/// Returns null if the ability doesn't change the type.
({PokemonType type1, PokemonType? type2})? getAbilityTypeOverride({
  required String? ability,
  required String pokemonName,
  required Weather weather,
  Terrain terrain = Terrain.none,
  String? heldItem,
}) {
  if (ability == null) return null;

  // Forecast: Castform only
  if (ability == 'Forecast' && pokemonName.toLowerCase().contains('castform')) {
    switch (weather) {
      case Weather.sun:
      case Weather.harshSun:
        return (type1: PokemonType.fire, type2: null);
      case Weather.rain:
      case Weather.heavyRain:
        return (type1: PokemonType.water, type2: null);
      case Weather.snow:
        return (type1: PokemonType.ice, type2: null);
      default:
        return (type1: PokemonType.normal, type2: null);
    }
  }

  // Mimicry: type changes based on terrain
  if (ability == 'Mimicry' && terrain != Terrain.none) {
    switch (terrain) {
      case Terrain.electric:
        return (type1: PokemonType.electric, type2: null);
      case Terrain.grassy:
        return (type1: PokemonType.grass, type2: null);
      case Terrain.misty:
        return (type1: PokemonType.fairy, type2: null);
      case Terrain.psychic:
        return (type1: PokemonType.psychic, type2: null);
      default:
        return null;
    }
  }

  // Multitype (Arceus): type changes based on held Plate
  if (ability == 'Multitype' && heldItem != null) {
    const plateTypes = {
      'flame-plate': PokemonType.fire, 'splash-plate': PokemonType.water,
      'meadow-plate': PokemonType.grass, 'zap-plate': PokemonType.electric,
      'icicle-plate': PokemonType.ice, 'fist-plate': PokemonType.fighting,
      'toxic-plate': PokemonType.poison, 'earth-plate': PokemonType.ground,
      'sky-plate': PokemonType.flying, 'mind-plate': PokemonType.psychic,
      'insect-plate': PokemonType.bug, 'stone-plate': PokemonType.rock,
      'spooky-plate': PokemonType.ghost, 'draco-plate': PokemonType.dragon,
      'dread-plate': PokemonType.dark, 'iron-plate': PokemonType.steel,
      'pixie-plate': PokemonType.fairy,
    };
    final t = plateTypes[heldItem];
    if (t != null) return (type1: t, type2: null);
  }

  // RKS System (Silvally): type changes based on held Memory
  if (ability == 'RKS System' && heldItem != null && heldItem.endsWith('-memory')) {
    final typeName = heldItem.substring(0, heldItem.length - '-memory'.length);
    for (final t in PokemonType.values) {
      if (t.name == typeName) return (type1: t, type2: null);
    }
  }

  return null;
}

// ====== Priority immunity (여왕의위엄/비비드바디/아머테일) ======

const Set<String> _priorityBlockers = {'Queenly Majesty', 'Dazzling', 'Armor Tail'};

/// Returns true if [defenderAbility] blocks priority moves.
bool isPriorityImmune(String? defenderAbility) =>
    defenderAbility != null && _priorityBlockers.contains(defenderAbility);

// ====== Type immunity overrides ======

/// Returns true if [attackerAbility] allows Normal/Fighting to hit Ghost.
bool canHitGhost(String? attackerAbility) =>
    attackerAbility == 'Scrappy' || attackerAbility == "Mind's Eye";

// Corrosion has no damage-calc surface — it only unlocks poison
// status on Steel/Poison targets, which is a battle-flow concern,
// not a type-effectiveness one. No helper needed here; damage
// calculation ignores the ability entirely.

// ====== Tera Shell ======

/// Returns modified effectiveness when defender has Tera Shell at full HP.
/// Super effective moves become [reduction] (default 0.5x).
double applyTeraShell({
  required String? defenderAbility,
  required double defenderHpPercent,
  required double effectiveness,
  double reduction = 0.5,
}) {
  if (defenderAbility == 'Tera Shell' &&
      defenderHpPercent >= 100 &&
      effectiveness > 1.0) {
    return reduction;
  }
  return effectiveness;
}

// ====== Wonder Guard (불가사의부적) ======

/// Returns true if Wonder Guard blocks the attack (non-super-effective).
bool isWonderGuardImmune(String? defenderAbility, double effectiveness) =>
    defenderAbility == 'Wonder Guard' && effectiveness <= 1.0;

// ====== Guts (근성) ======

/// Returns true if [ability] negates burn damage reduction.
bool negatesBurn(String? ability) => ability == 'Guts';

// ====== Infiltrator (틈새포착) ======

/// Returns true if [ability] bypasses screens (Reflect/Light Screen).
bool bypassesScreens(String? ability) => ability == 'Infiltrator';

// ====== Sturdy (옹골참) ======

/// Returns true if [defenderAbility] blocks OHKO moves via Sturdy.
bool isSturdyOhkoImmune(String? defenderAbility) =>
    defenderAbility == 'Sturdy';

// ====== Klutz (서투름) ======

/// Returns true if [ability] nullifies the held item.
bool isKlutz(String? ability) => ability == 'Klutz';

// ====== Ability power boost lookup tables ======

/// Tag-based power boosts: ability → (required tag, multiplier)
const _tagPowerBoosts = <String, (String, double)>{
  // Tough Claws handled separately (contact tag check)
  'Iron Fist': (MoveTags.punch, kMinorPowerBoost),
  'Reckless': (MoveTags.recoil, kMinorPowerBoost),
  'Strong Jaw': (MoveTags.bite, kMajorPowerBoost),
  'Mega Launcher': (MoveTags.pulse, kMajorPowerBoost),
  'Sharpness': (MoveTags.slice, kMajorPowerBoost),
};

/// Type-based power boosts: ability → (required type, multiplier)
const _typePowerBoosts = <String, (PokemonType, double)>{
  'Steelworker': (PokemonType.steel, kMajorPowerBoost),
  'Steely Spirit': (PokemonType.steel, kMajorPowerBoost),
  'Transistor': (PokemonType.electric, kMediumPowerBoost),
  "Dragon's Maw": (PokemonType.dragon, kMajorPowerBoost),
  'Rocky Payload': (PokemonType.rock, kMajorPowerBoost),
  'Fire Mane': (PokemonType.fire, kMajorPowerBoost),
};

/// Pinch abilities: ability → type that gets boosted at ≤33% HP
const _pinchAbilityTypes = <String, PokemonType>{
  'Blaze': PokemonType.fire,
  'Overgrow': PokemonType.grass,
  'Torrent': PokemonType.water,
  'Swarm': PokemonType.bug,
};

// ====== Weight modifiers (헤비메탈/라이트메탈) ======

/// Returns weight multiplier from ability (Heavy Metal 2x, Light Metal 0.5x).
double getWeightAbilityModifier(String? ability) {
  if (ability == 'Heavy Metal') return 2.0;
  if (ability == 'Light Metal') return 0.5;
  return 1.0;
}
