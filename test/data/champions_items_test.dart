import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:damage_calc/data/champions_items.dart';
import 'package:damage_calc/data/itemdex.dart';

/// The Champions item allowlist comes straight from the ROM
/// (tools/fetch_champions_items.py). Users reported Choice Specs and
/// Assault Vest — items Champions doesn't have — in the Champions-only
/// item picker: the picker was keyed off the itemdex's "usable in
/// battle" flag, which says nothing about Champions. These pin the
/// roster's shape so a source or parser change can't quietly ship a
/// list that hides Leftovers or re-admits Choice Specs.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Set<String>> allowlist() async {
    final raw = json.decode(
        await rootBundle.loadString('assets/champions_items.json'));
    return (raw['items'] as List).cast<String>().toSet();
  }

  test('staple Champions items are legal, mainline-only ones are not', () async {
    final legal = await allowlist();
    expect(legal.length, greaterThan(100));
    for (final k in const [
      'choice-scarf', 'leftovers', 'life-orb', 'focus-sash', 'kings-rock',
      'sitrus-berry', 'charizardite-x', 'grassy-seed',
    ]) {
      expect(legal, contains(k), reason: k);
    }
    for (final k in const ['eviolite', 'heavy-duty-boots']) {
      expect(legal, isNot(contains(k)), reason: k);
    }
  });

  test('v1.3.0 (2026-12-02) items are legal via the manual list until the ROM table lists them', () async {
    final legal = await allowlist();
    for (final k in const [
      'choice-band', 'choice-specs', 'assault-vest', 'weakness-policy',
      'toxic-orb', 'flame-orb', 'mirror-herb', 'adrenaline-orb',
      'latiasite', 'latiosite', 'heatranite', 'tatsugirinite',
    ]) {
      expect(legal, contains(k), reason: k);
    }
  });

  test('every allowlisted key is a held item in the itemdex', () async {
    final legal = await allowlist();
    final dex = await loadItemdex();
    for (final k in legal) {
      expect(dex[k], isNotNull, reason: '$k missing from items.json');
      expect(dex[k]!.held, isTrue, reason: '$k is not a held item');
    }
  });

  group('isChampionsItem', () {
    test('answers from the loaded allowlist', () async {
      await loadChampionsItems();
      expect(isChampionsItem('leftovers'), isTrue);
      expect(isChampionsItem('eviolite'), isFalse);
    });
  });
}
