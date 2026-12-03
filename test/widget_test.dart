import 'package:flutter_test/flutter_test.dart';
import 'package:buku_pintar_sawit/domain/pmh_engine.dart';

void main() {
  test('SmartPmhEngine menghitung klasifikasi S2 dan dosis dengan benar', () {
    const engine = SmartPmhEngine();
    final result = engine.calculatePlan(
      plantingYear: 2017,
      currentYear: 2026,
      totalPalms: 272,
      soilType: SoilType.pmk,
      topography: Topography.flat,
      seedStatus: SeedStatus.nonCertified,
    );

    expect(result.landClass, LandClass.s2);
    expect(result.applicationsPerYear, 2);
    expect(result.lines.isNotEmpty, true);
  });
}
