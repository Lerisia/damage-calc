import 'package:flutter_test/flutter_test.dart';
import 'package:damage_calc/data/abilitydex.dart';
import 'package:damage_calc/data/itemdex.dart';
import 'package:damage_calc/data/movedex.dart';

/// Pokémon Champions 1.3.0 (2026-12-02) text, taken from the ROM text
/// tables in projectpokemon/champout (rom-txt/{usa,kor,jpn}): the new
/// ability Special Order (TOKUSEI_320), the new item Adrenaline Orb
/// (ITEMNAME_846), and descriptions whose numbers changed.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('abilities', () {
    test('Special Order exists with official KO/JA names', () async {
      final dex = await loadAbilitydex();
      final a = dex['Special Order'];
      expect(a, isNotNull);
      expect(a!.nameKo, '특상');
      expect(a.nameJa, 'とくじょう');
      expect(a.descKo, contains('특수공격이 1단계'));
    });

    test('no ability falls back to its English name for Japanese', () async {
      // Fire Mane shipped with nameJa == "Fire Mane" (caught 2026-12-02).
      final dex = await loadAbilitydex();
      final bad = dex.values
          .where((a) => a.nameJa == a.nameEn)
          .map((a) => a.nameEn)
          .toList();
      expect(bad, isEmpty, reason: bad.join(', '));
    });

    test('Toxic Boost and Battle Bond describe the Champions effect', () async {
      final dex = await loadAbilitydex();
      expect(dex['Toxic Boost']!.descKo, contains('2배'));
      expect(dex['Toxic Boost']!.descEn, contains('Doubles'));
      // Gen 7 text spoke of turning into Ash-Greninja; Champions (like SV)
      // boosts Atk / SpA / Spe once per battle instead.
      expect(dex['Battle Bond']!.descKo, isNot(contains('지우개굴닌자')));
      expect(dex['Battle Bond']!.descKo, contains('1단계'));
    });
  });

  group('items', () {
    test('Adrenaline Orb exists with official KO/JA names', () async {
      final items = await loadItemdex();
      final orb = items['adrenaline-orb']!;
      expect(orb.nameKo, '주눅구슬');
      expect(orb.nameJa, 'ビビリだま');
      expect(orb.nameEn, 'Adrenaline Orb');
    });
  });

  group('moves', () {
    test('Rock Slide flinch chance is 20% in the Korean text', () async {
      final moves = await loadMovedex();
      final rs = moves['Rock Slide']!;
      expect(rs.descKo, contains('20%'));
      expect(rs.descKo, isNot(contains('30%')));
      expect(rs.descJa, contains('２０％'));
    });
  });
}
