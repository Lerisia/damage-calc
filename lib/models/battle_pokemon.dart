import '../data/champions_usage.dart';
import '../data/movedex.dart';
import '../data/pokedex.dart';
import '../i18n/app_strings.dart';
import '../calc/champions_mode.dart';
import '../calc/stacking_moves.dart';
import 'dynamax.dart';
import 'move_tags.dart';
import 'gender.dart';
import 'nature.dart';
import 'pokemon.dart';
import 'terastal.dart';
import 'move.dart';
import 'nature_profile.dart';
import 'rank.dart';
import 'stats.dart';
import 'status.dart';
import 'type.dart';
import '../data/ability_variants.dart' as variants;

/// Holds all configuration state for one side of a battle (attacker or defender)
class BattlePokemonState {
  String pokemonName;
  String pokemonNameKo;
  String pokemonNameJa;
  String? pokemonNameEn;
  int dexNumber;

  String get localizedPokemonName => AppStrings.name(
    nameKo: pokemonNameKo, nameEn: pokemonNameEn, nameJa: pokemonNameJa, name: pokemonName);

  bool finalEvo;
  Gender gender;
  int genderRate;
  PokemonType type1;
  PokemonType? type2;
  /// Optional third type for in-battle modifications (Forest's Curse,
  /// Trick-or-Treat) or user overrides. `null` for the typical
  /// species default. Burn Up / Double Shock leaves the user with
  /// fewer types — that's expressed by setting [type1] (and possibly
  /// [type2]) to `PokemonType.typeless` rather than nulling [type1].
  PokemonType? type3;
  double weight; // kg
  Stats baseStats;
  List<String> pokemonAbilities;
  String? selectedAbility;
  int level;
  NatureProfile nature;
  Stats iv;
  Stats ev;
  List<Move?> moves;
  List<PokemonType?> typeOverrides;
  List<MoveCategory?> categoryOverrides;
  List<int?> powerOverrides;
  List<int?> hitOverrides;
  List<bool> criticals;
  List<bool> zMoves;
  String? selectedItem;
  DynamaxState dynamax;
  TerastalState terastal;
  bool canDynamax;
  bool canGmax;
  bool isMega;
  Rank rank;
  /// HP as a percentage of max — kept as a double so users can enter
  /// chip-damage fractions like 1/16 (= 6.25 %) exactly. Threshold
  /// checks (Multiscale ≥ 100, pinch berries ≤ 33, …) compare against
  /// integer cutoffs so the extra precision doesn't change behavior
  /// for whole-percent inputs.
  double hpPercent;
  StatusCondition status;

  // Self-applied battle conditions
  bool charge; // Charge: next Electric move deals 2x damage
  bool tailwind;
  // Defensive conditions
  bool reflect;
  bool lightScreen;
  bool auroraVeil;
  // ===== Doubles-only scenario flags (ignored in Singles) =====
  /// Attacker's spread move is hitting 2 targets → 0.75× per-target reduction.
  bool spreadTargets;
  /// Ally used Helping Hand this turn → attacker's moves × 1.5.
  bool helpingHand;
  /// Ally has Power Spot → attacker's moves × 1.3.
  bool allyPowerSpot;
  /// Ally has Battery → attacker's special moves × 1.3.
  bool allyBattery;
  /// Ally has Steely Spirit → attacker's Steel moves × 1.5 (stacks with
  /// the attacker's own Steely Spirit).
  bool allySteelySpirit;
  /// Ally has Friend Guard → attacker takes 0.75× incoming (defender side).
  bool allyFriendGuard;
  /// Ally has Flower Gift → in Sun, attacker Attack × 1.5, ally SpDef × 1.5.
  bool allyFlowerGift;
  /// Ally has Plus or Minus → attacker with Plus/Minus has SpA × 1.5.
  bool allyPlusMinus;

  /// Render the alternate-color (shiny / 色違い / 이로치) sprite for
  /// this Pokémon. Visual only — has no effect on damage / stats /
  /// abilities / anything else the calculator computes. Persisted in
  /// saved samples so the user's choice survives load/save cycles.
  bool shiny;

  BattlePokemonState({
    this.pokemonName = 'Bulbasaur',
    this.pokemonNameKo = '이상해씨',
    this.pokemonNameJa = 'フシギダネ',
    this.pokemonNameEn,
    this.dexNumber = 1,
    this.finalEvo = false,
    this.gender = Gender.unset,
    this.genderRate = 4,
    this.type1 = PokemonType.grass,
    this.type2 = PokemonType.poison,
    this.type3,
    this.weight = 6.9,
    Stats? baseStats,
    List<String>? pokemonAbilities,
    this.selectedAbility = 'Overgrow',
    this.level = 50,
    this.nature = NatureProfile.neutral,
    Stats? iv,
    Stats? ev,
    List<Move?>? moves,
    List<PokemonType?>? typeOverrides,
    List<MoveCategory?>? categoryOverrides,
    List<int?>? powerOverrides,
    List<int?>? hitOverrides,
    List<bool>? criticals,
    List<bool>? zMoves,
    this.selectedItem,
    this.dynamax = DynamaxState.none,
    this.terastal = const TerastalState(),
    this.canDynamax = true,
    this.canGmax = false,
    this.isMega = false,
    this.rank = const Rank(),
    this.hpPercent = 100.0,
    this.status = StatusCondition.none,
    this.charge = false,
    this.tailwind = false,
    this.reflect = false,
    this.lightScreen = false,
    this.auroraVeil = false,
    this.spreadTargets = false,
    this.helpingHand = false,
    this.allyPowerSpot = false,
    this.allyBattery = false,
    this.allySteelySpirit = false,
    this.allyFriendGuard = false,
    this.allyFlowerGift = false,
    this.allyPlusMinus = false,
    this.shiny = false,
  })  : baseStats = baseStats ?? const Stats(
            hp: 45, attack: 49, defense: 49,
            spAttack: 65, spDefense: 65, speed: 45),
        pokemonAbilities = pokemonAbilities ?? ['Overgrow', 'Chlorophyll'],
        iv = iv ?? const Stats(
            hp: 31, attack: 31, defense: 31,
            spAttack: 31, spDefense: 31, speed: 31),
        ev = ev ?? const Stats(
            hp: 0, attack: 0, defense: 0,
            spAttack: 0, spDefense: 0, speed: 0),
        moves = moves ?? [null, null, null, null],
        typeOverrides = typeOverrides ?? [null, null, null, null],
        categoryOverrides = categoryOverrides ?? [null, null, null, null],
        powerOverrides = powerOverrides ?? [null, null, null, null],
        hitOverrides = hitOverrides ?? [null, null, null, null],
        criticals = criticals ?? [false, false, false, false],
        zMoves = zMoves ?? [false, false, false, false];

  Map<String, dynamic> toJson() => {
    'pokemonName': pokemonName,
    'pokemonNameKo': pokemonNameKo,
    'pokemonNameJa': pokemonNameJa,
    'pokemonNameEn': pokemonNameEn,
    'dexNumber': dexNumber,
    'finalEvo': finalEvo,
    'gender': gender.name,
    'genderRate': genderRate,
    'type1': type1.name,
    'type2': type2?.name,
    'type3': type3?.name,
    'weight': weight,
    'baseStats': baseStats.toJson(),
    'pokemonAbilities': pokemonAbilities,
    'selectedAbility': selectedAbility,
    'level': level,
    'nature': nature.toJson(),
    'iv': iv.toJson(),
    'ev': ev.toJson(),
    'moves': moves.map((m) => m?.toJson()).toList(),
    'typeOverrides': typeOverrides.map((t) => t?.name).toList(),
    'categoryOverrides': categoryOverrides.map((c) => c?.name).toList(),
    'powerOverrides': powerOverrides,
    'hitOverrides': hitOverrides,
    'criticals': criticals,
    'zMoves': zMoves,
    'selectedItem': selectedItem,
    'dynamax': dynamax.name,
    'terastal': terastal.toJson(),
    'canDynamax': canDynamax,
    'canGmax': canGmax,
    'isMega': isMega,
    'rank': rank.toJson(),
    'hpPercent': hpPercent,
    'status': status.name,
    'charge': charge,
    'tailwind': tailwind,
    'reflect': reflect,
    'lightScreen': lightScreen,
    'auroraVeil': auroraVeil,
    'spreadTargets': spreadTargets,
    'helpingHand': helpingHand,
    'allyPowerSpot': allyPowerSpot,
    'allyBattery': allyBattery,
    'allySteelySpirit': allySteelySpirit,
    'allyFriendGuard': allyFriendGuard,
    'allyFlowerGift': allyFlowerGift,
    'allyPlusMinus': allyPlusMinus,
    'shiny': shiny,
  };

  factory BattlePokemonState.fromJson(Map<String, dynamic> json) {
    return BattlePokemonState(
      pokemonName: json['pokemonName'] as String,
      pokemonNameKo: json['pokemonNameKo'] as String,
      pokemonNameJa: json['pokemonNameJa'] as String? ?? '',
      pokemonNameEn: json['pokemonNameEn'] as String?,
      dexNumber: json['dexNumber'] as int? ?? 1,
      finalEvo: json['finalEvo'] as bool? ?? false,
      gender: Gender.values.byName(json['gender'] as String),
      genderRate: json['genderRate'] as int? ?? 4,
      type1: PokemonType.values.byName(json['type1'] as String),
      type2: json['type2'] != null
          ? PokemonType.values.byName(json['type2'] as String)
          : null,
      type3: json['type3'] != null
          ? PokemonType.values.byName(json['type3'] as String)
          : null,
      weight: (json['weight'] as num).toDouble(),
      baseStats: Stats.fromJson(json['baseStats'] as Map<String, dynamic>),
      pokemonAbilities: List<String>.from(json['pokemonAbilities'] as List),
      selectedAbility: json['selectedAbility'] as String?,
      level: json['level'] as int? ?? 50,
      nature: NatureProfile.fromAny(json['nature']),
      iv: Stats.fromJson(json['iv'] as Map<String, dynamic>),
      ev: Stats.fromJson(json['ev'] as Map<String, dynamic>),
      moves: (json['moves'] as List).map((m) =>
          m != null ? Move.fromJson(m as Map<String, dynamic>) : null).toList(),
      typeOverrides: (json['typeOverrides'] as List).map((t) =>
          t != null ? PokemonType.values.byName(t as String) : null).toList(),
      categoryOverrides: (json['categoryOverrides'] as List).map((c) =>
          c != null ? MoveCategory.values.byName(c as String) : null).toList(),
      powerOverrides: List<int?>.from(json['powerOverrides'] as List),
      hitOverrides: json['hitOverrides'] != null
          ? List<int?>.from(json['hitOverrides'] as List)
          : null,
      criticals: List<bool>.from(json['criticals'] as List),
      zMoves: json['zMoves'] != null
          ? List<bool>.from(json['zMoves'] as List)
          : null,
      selectedItem: json['selectedItem'] as String?,
      dynamax: DynamaxState.values.byName(json['dynamax'] as String),
      terastal: TerastalState.fromJson(json['terastal'] as Map<String, dynamic>),
      canDynamax: json['canDynamax'] as bool? ?? true,
      canGmax: json['canGmax'] as bool? ?? false,
      isMega: json['isMega'] as bool? ?? false,
      rank: Rank.fromJson(json['rank'] as Map<String, dynamic>),
      hpPercent: (json['hpPercent'] as num?)?.toDouble() ?? 100.0,
      status: StatusCondition.values.byName(json['status'] as String),
      charge: json['charge'] as bool? ?? false,
      tailwind: json['tailwind'] as bool? ?? false,
      reflect: json['reflect'] as bool? ?? false,
      lightScreen: json['lightScreen'] as bool? ?? false,
      auroraVeil: json['auroraVeil'] as bool? ?? false,
      spreadTargets: json['spreadTargets'] as bool? ?? false,
      helpingHand: json['helpingHand'] as bool? ?? false,
      allyPowerSpot: json['allyPowerSpot'] as bool? ?? false,
      allyBattery: json['allyBattery'] as bool? ?? false,
      allySteelySpirit: json['allySteelySpirit'] as bool? ?? false,
      allyFriendGuard: json['allyFriendGuard'] as bool? ?? false,
      allyFlowerGift: json['allyFlowerGift'] as bool? ?? false,
      allyPlusMinus: json['allyPlusMinus'] as bool? ?? false,
      shiny: json['shiny'] as bool? ?? false,
    );
  }

  void reset() {
    pokemonName = 'Bulbasaur';
    pokemonNameKo = '이상해씨';
    pokemonNameJa = 'フシギダネ';
    pokemonNameEn = null;
    dexNumber = 1;
    finalEvo = false;
    gender = Gender.unset;
    genderRate = 4;
    type1 = PokemonType.grass;
    type2 = PokemonType.poison;
    type3 = null;
    weight = 6.9;
    baseStats = const Stats(
        hp: 45, attack: 49, defense: 49,
        spAttack: 65, spDefense: 65, speed: 45);
    pokemonAbilities = ['Overgrow', 'Chlorophyll'];
    selectedAbility = 'Overgrow';
    level = 50;
    nature = NatureProfile.neutral;
    iv = const Stats(
        hp: 31, attack: 31, defense: 31,
        spAttack: 31, spDefense: 31, speed: 31);
    ev = const Stats(
        hp: 0, attack: 0, defense: 0,
        spAttack: 0, spDefense: 0, speed: 0);
    moves = [null, null, null, null];
    typeOverrides = [null, null, null, null];
    categoryOverrides = [null, null, null, null];
    powerOverrides = [null, null, null, null];
    hitOverrides = [null, null, null, null];
    criticals = [false, false, false, false];
    zMoves = [false, false, false, false];
    selectedItem = null;
    dynamax = DynamaxState.none;
    terastal = const TerastalState();
    canDynamax = true;
    canGmax = false;
    isMega = false;
    rank = const Rank();
    hpPercent = 100.0;
    status = StatusCondition.none;
    charge = false;
    tailwind = false;
    reflect = false;
    lightScreen = false;
    auroraVeil = false;
    spreadTargets = false;
    helpingHand = false;
    allyPowerSpot = false;
    allyBattery = false;
    allySteelySpirit = false;
    allyFriendGuard = false;
    allyFlowerGift = false;
    allyPlusMinus = false;
    shiny = false;
  }

  /// Apply a Pokemon species selection, updating all relevant fields.
  /// Turn off the mechanics Pokémon Champions doesn't have: Dynamax,
  /// Terastal and Z-Moves.
  ///
  /// Champions-only mode hides their controls, and a state carried over
  /// from extended mode (or loaded from a saved sample) could otherwise
  /// keep applying one with nothing on screen to explain it.
  ///
  /// Terastal is reset whole, type included: the picker sets type and
  /// activation together and its "no Tera" option clears both, so this
  /// lands exactly where turning Terastal off by hand does.
  ///
  /// Returns whether anything actually changed.
  bool clearNonChampionsMechanics() {
    var changed = false;
    if (dynamax != DynamaxState.none) {
      dynamax = DynamaxState.none;
      changed = true;
    }
    if (terastal.active) {
      terastal = const TerastalState();
      changed = true;
    }
    if (zMoves.any((z) => z)) {
      zMoves = [false, false, false, false];
      changed = true;
    }
    return changed;
  }

  /// The form this Pokémon would toggle into — its mega/primal form
  /// when in base form, or the base species when already transformed.
  /// Null when the toggle doesn't apply.
  ///
  /// Requires a legal stone: the item must be *this* species' own Mega
  /// Stone or Primal orb. Held-forme items (Ogerpon masks, Rusted
  /// Sword) are excluded — holding one already *is* the form, so there
  /// is nothing to toggle.
  Pokemon? get megaToggleTarget {
    if (!isPokedexLoaded) return null;
    final current = pokedexByName(pokemonName);
    final asForm = current?.formChange;
    if (asForm == 'mega' || asForm == 'primal') {
      // Transformed — go back to the species we came from.
      return pokedexByName(current!.baseSpecies!);
    }
    return togglableMegaFor(pokemonName, selectedItem);
  }

  /// Whether the mega/primal toggle button should be offered.
  bool get canToggleMegaForm => megaToggleTarget != null;

  /// The in-battle form this Pokémon switches to or back from
  /// (Aegislash ↔ Blade Forme …); null when it has none.
  Pokemon? get battleFormToggleTarget {
    if (!isPokedexLoaded) return null;
    final current = pokedexByName(pokemonName);
    if (current?.formChange == 'battle') {
      return pokedexByName(current!.baseSpecies!);
    }
    return battleFormFor(pokemonName);
  }

  /// True while the Pokémon is in its in-battle form.
  bool get isBattleForm => pokedexByName(pokemonName)?.formChange == 'battle';

  /// Whatever form toggle applies: Mega/Primal takes the slot when the
  /// held stone allows it, otherwise an in-battle form change.
  Pokemon? get formToggleTarget => megaToggleTarget ?? battleFormToggleTarget;
  bool get canToggleForm => formToggleTarget != null;

  /// Switch to [formToggleTarget] with the same contract as
  /// [toggleMegaForm]: the build stays, the species changes.
  bool toggleForm() => _switchTo(formToggleTarget);

  /// Toggle between base form and its mega/primal form, keeping the
  /// build intact.
  ///
  /// Unlike [applyPokemon] this preserves moves, EVs, IVs, nature,
  /// level and the held stone — only species identity and what derives
  /// from it (stats, typing, ability pool, weight) changes. Mega and
  /// Dynamax/Terastal are mutually exclusive, so those are cleared.
  ///
  /// Returns false when there is nothing to toggle.
  bool toggleMegaForm() => _switchTo(megaToggleTarget);

  bool _switchTo(Pokemon? target) {
    if (target == null) return false;

    pokemonName = target.name;
    pokemonNameKo = target.nameKo;
    pokemonNameJa = target.nameJa;
    pokemonNameEn = target.nameEn;
    dexNumber = target.dexNumber;
    type1 = target.type1;
    type2 = target.type2;
    type3 = null;
    weight = target.weight;
    baseStats = target.baseStats;
    pokemonAbilities = target.abilities;
    // Toggling back to a multi-ability base lands on the same ability a
    // fresh load would (Greninja → Protean, not Torrent), so a Battle
    // Bond / Mega round trip doesn't silently change the calc.
    selectedAbility = expandAbilityKey(_startingAbility(target));
    isMega = target.isMega;
    canDynamax = target.canDynamax;
    canGmax = target.canGmax;
    // A transformed Pokémon can't also Terastallize or Dynamax.
    if (target.formChange == 'mega' || target.formChange == 'primal') {
      terastal = const TerastalState();
      dynamax = DynamaxState.none;
      zMoves = [false, false, false, false];
    }
    return true;
  }

  void applyPokemon(Pokemon pokemon) {
    pokemonName = pokemon.name;
    pokemonNameKo = pokemon.nameKo;
    pokemonNameJa = pokemon.nameJa;
    pokemonNameEn = pokemon.nameEn;
    dexNumber = pokemon.dexNumber;
    finalEvo = pokemon.finalEvo;
    canDynamax = pokemon.canDynamax;
    canGmax = pokemon.canGmax;
    isMega = pokemon.isMega;
    dynamax = DynamaxState.none;
    terastal = const TerastalState();
    // A newly picked Pokémon enters fresh: full HP, no stat stages, no
    // status, no charge. Side conditions (screens, Tailwind, ally
    // flags) belong to the side and stay.
    hpPercent = 100.0;
    rank = const Rank();
    status = StatusCondition.none;
    charge = false;
    if (isMega) {
      zMoves = [false, false, false, false];
    }
    genderRate = pokemon.genderRate;
    if (pokemon.genderRate == -1) {
      gender = Gender.genderless;
    } else if (pokemon.genderRate == 0) {
      gender = Gender.male;
    } else if (pokemon.genderRate == 8) {
      gender = Gender.female;
    } else {
      gender = Gender.unset;
    }
    type1 = pokemon.type1;
    type2 = pokemon.type2;
    type3 = null;
    weight = pokemon.weight;
    baseStats = pokemon.baseStats;
    pokemonAbilities = pokemon.abilities;
    final firstAbility = pokemon.abilities.isNotEmpty ? pokemon.abilities.first : null;
    selectedAbility = expandAbilityKey(firstAbility);
    if (pokemon.requiredItem != null) {
      selectedItem = pokemon.requiredItem;
    } else {
      selectedItem = null;
    }
    // Terapagos's Stellar Form only exists while Terastallized, so
    // loading it auto-activates Terastal. Match by substring since the
    // form reaches us under either convention — the kebab id
    // `terapagos-stellar` or the display name `Terapagos (Stellar Form)`.
    final loadedName = pokemon.name.toLowerCase();
    if (loadedName.contains('terapagos') && loadedName.contains('stellar')) {
      terastal = const TerastalState(active: true, teraType: PokemonType.stellar);
    }

    _applyChampionsUsageDefaults(pokemon);
  }

  /// Hydrate the freshly-loaded species with curator-chosen defaults
  /// (ability/item/nature/moves) pulled from the Champions Singles
  /// usage snapshot. Silently no-ops when the species is uncurated or
  /// the cache hasn't loaded yet — in either case the earlier
  /// [applyPokemon] body has already set sane fallbacks.
  void _applyChampionsUsageDefaults(Pokemon pokemon) {
    final usage = championsUsageFor(pokemon.name);
    if (usage == null) {
      // Uncurated → wipe the moveset so we don't carry stale slots
      // over from the previous species.
      _resetMoveSlots();
      return;
    }

    // Ability: the curated top pick when the species can legally run
    // it (protects against data drift), else the first ability.
    selectedAbility = expandAbilityKey(_startingAbility(pokemon));

    // Item: mega forms already pinned their stone above; base forms
    // take the community's top pick as-is, Mega Stones included.
    //
    // Stones used to be skipped here — before the mega toggle existed
    // a base form holding one could never actually transform, so the
    // loader reached past it. Now the toggle makes that state the
    // honest one: the stone really is the #1 item, and the user taps
    // the button to Mega Evolve. Loading still leaves the base form.
    if (pokemon.requiredItem == null && usage.items.isNotEmpty) {
      selectedItem = usage.items.first.name;
    }

    if (usage.natures.isNotEmpty) {
      final natName = usage.natures.first.name.toLowerCase();
      try {
        nature = NatureProfile.fromNature(Nature.values.byName(natName));
      } catch (_) {
        // Unknown / non-canonical name — keep the current nature.
      }
    }

    // EV spread: pull the community's most-adopted SP spread (stored
    // in Champions SP units) and convert to the EV representation the
    // calc uses internally. Loading a species now lands on a real
    // build instead of a blank 0-EV sheet.
    if (usage.defaultSp != null) {
      ev = ChampionsMode.spToEvStats(usage.defaultSp!);
    }

    _resetMoveSlots();
    final defaults = usage.defaultMoves;
    for (int i = 0; i < defaults.length && i < 4; i++) {
      final m = findMoveByName(defaults[i].name);
      moves[i] = m;
      // Stacking-power moves (Last Respects, Rage Fist) need a
      // powerOverride pre-set to match the ×N chip's default tier,
      // otherwise the UI shows e.g. ×3 while the calc uses base 50.
      if (m != null && isStackingPower(m)) {
        powerOverrides[i] = stackingPower(m, stackingDefaultTier(m));
      }
      // Mirror the manual-selection path: always-crit moves (Flower
      // Trick, Frost Breath, Surging Strikes, Wicked Blow, …) should
      // come in with the crit toggle already on so the displayed
      // damage matches what the move actually does.
      if (m != null) {
        criticals[i] = m.hasTag(MoveTags.alwaysCrit);
      }
    }
  }

  /// The ability a freshly loaded [pokemon] starts with: the Champions
  /// usage top pick when the species can legally run it, otherwise its
  /// first ability. Shared by [applyPokemon] and the form toggles.
  String? _startingAbility(Pokemon pokemon) {
    final usage = championsUsageFor(pokemon.name);
    if (usage != null && usage.abilities.isNotEmpty) {
      final curated = usage.abilities.first.name;
      if (pokemon.abilities.contains(curated)) return curated;
    }
    return pokemon.abilities.isNotEmpty ? pokemon.abilities.first : null;
  }

  void _resetMoveSlots() {
    moves = [null, null, null, null];
    typeOverrides = [null, null, null, null];
    categoryOverrides = [null, null, null, null];
    powerOverrides = [null, null, null, null];
    hitOverrides = [null, null, null, null];
    criticals = [false, false, false, false];
    zMoves = [false, false, false, false];
  }

  /// Map an ability group key (as stored in `pokemon.abilities`) to the
  /// state key the ability picker / damage calc expects. Null-tolerant
  /// wrapper over the registry's [variants.expandAbilityKey].
  static String? expandAbilityKey(String? key) =>
      key == null ? null : variants.expandAbilityKey(key);
}
