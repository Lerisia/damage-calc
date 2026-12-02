import 'package:flutter_test/flutter_test.dart';
import 'package:damage_calc/data/pokedex.dart';

/// Champions 1.3.0 Megas. The ROM text tables name two abilities no
/// base species of the patch owns — Water Compaction (みずがため,
/// lava hardening under water → Mega Heatran) and Special Order
/// (特上, the sushi grade → Mega Tatsugiri). Assigned on the user's
/// call on 2026-12-02 ("지금 걍 넣어버리죠") ahead of the masterdata
/// dump; confirm against champout personal.json when it lands and
/// fix here if the ROM disagrees.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Mega Heatran and Mega Tatsugiri carry their Champions abilities', () async {
    final dex = await loadPokedex();
    Iterable<String> abilitiesOf(String n) =>
        dex.firstWhere((p) => p.name == n).abilities;
    expect(abilitiesOf('Mega Heatran'), equals(['Water Compaction']));
    expect(abilitiesOf('Mega Tatsugiri'), equals(['Special Order']));
  });
}
