import 'package:flutter_test/flutter_test.dart';
import 'package:damage_calc/data/movedex.dart';

/// Pokémon Champions balance update of 2026-12-02 (v1.3.0), from the
/// official patch notes (serebii.net/pokemonchampions/patch.shtml,
/// mynintendonews 2026-11-18): four moves go to 100 % accuracy and
/// Rock Slide goes 90 → 95 % (its flinch chance 30 → 20 %). These apply
/// to every Champions regulation; the ROM dump (champout waza.json)
/// confirms them on arrival via tools/champout_patch_diff.py --audit.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('v1.3.0 accuracy changes', () async {
    final moves = await loadMovedex();
    expect(moves['Screech']!.accuracy, 100);      // was 85
    expect(moves['Steel Wing']!.accuracy, 100);   // was 90
    expect(moves['Metal Sound']!.accuracy, 100);  // was 85
    expect(moves['Frost Breath']!.accuracy, 100); // was 90
    expect(moves['Rock Slide']!.accuracy, 95);    // was 90
  });
}
