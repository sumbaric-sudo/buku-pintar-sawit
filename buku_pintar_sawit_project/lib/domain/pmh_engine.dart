enum SoilType { mineralFertile, pmk, sandy, peat }

enum Topography { flat, undulating, hilly }

enum LandClass { s1, s2, s3, gambut }

enum SeedStatus { certified, nonCertified }

enum FertilizerCode {
  urea('UREA', 'Urea (46% N)', 50.0, n: 0.46),
  za('ZA', 'ZA (21% N)', 50.0, n: 0.21),
  rp('RP', 'Rock Phosphate (28% P2O5)', 50.0, p: 0.28),
  sp36('SP36', 'SP-36 (36% P2O5)', 50.0, p: 0.36),
  mop('MOP', 'MOP / KCl (60% K2O)', 50.0, k: 0.60),
  dolomit('DOLOMIT', 'Dolomit (18% MgO)', 50.0, mg: 0.18),
  borate('BORATE', 'Borate / HGFB (46% B2O3)', 25.0, b: 0.46),
  npk136274('NPK_13_6_27_4', 'NPK 13-6-27-4', 50.0, n: 0.13, p: 0.06, k: 0.27, mg: 0.04),
  npk1212172('NPK_12_12_17_2', 'NPK 12-12-17-2', 50.0, n: 0.12, p: 0.12, k: 0.17, mg: 0.02),
  npk151564('NPK_15_15_6_4', 'NPK 15-15-6-4', 50.0, n: 0.15, p: 0.15, k: 0.06, mg: 0.04);

  const FertilizerCode(
    this.dbCode,
    this.displayName,
    this.bagWeightKg, {
    this.n = 0.0,
    this.p = 0.0,
    this.k = 0.0,
    this.mg = 0.0,
    this.b = 0.0,
  });

  final String dbCode;
  final String displayName;
  final double bagWeightKg;
  final double n;
  final double p;
  final double k;
  final double mg;
  final double b;

  static FertilizerCode fromDb(String code) {
    return FertilizerCode.values.firstWhere(
      (e) => e.dbCode == code,
      orElse: () => FertilizerCode.urea,
    );
  }
}

class FertilizerPlanLine {
  const FertilizerPlanLine({
    required this.code,
    required this.yearlyKgPerPalm,
    required this.perAppKgPerPalm,
    required this.bagsPerApplication,
    required this.totalYearlyBags,
  });

  final FertilizerCode code;
  final double yearlyKgPerPalm;
  final double perAppKgPerPalm;
  final int bagsPerApplication;
  final int totalYearlyBags;
}

class PmhPlanResult {
  const PmhPlanResult({
    required this.landClass,
    required this.ageYears,
    required this.ageStageLabel,
    required this.applicationsPerYear,
    required this.calibrationFactor,
    required this.targetYieldTonHaYr,
    required this.lines,
  });

  final LandClass landClass;
  final int ageYears;
  final String ageStageLabel;
  final int applicationsPerYear;
  final double calibrationFactor;
  final double targetYieldTonHaYr;
  final List<FertilizerPlanLine> lines;
}

class SmartPmhEngine {
  const SmartPmhEngine();

  static LandClass classifyLand(SoilType soil, Topography topo) {
    if (soil == SoilType.peat) return LandClass.gambut;
    if (soil == SoilType.sandy || topo == Topography.hilly) return LandClass.s3;
    if (soil == SoilType.mineralFertile && topo == Topography.flat) {
      return LandClass.s1;
    }
    return LandClass.s2;
  }

  static String landClassLabel(LandClass lc) => switch (lc) {
        LandClass.s1 => 'S1',
        LandClass.s2 => 'S2',
        LandClass.s3 => 'S3',
        LandClass.gambut => 'GAMBUT',
      };

  PmhPlanResult calculatePlan({
    required int plantingYear,
    required int currentYear,
    required int totalPalms,
    required SoilType soilType,
    required Topography topography,
    required SeedStatus seedStatus,
  }) {
    final landClass = classifyLand(soilType, topography);
    final ageYears = (currentYear - plantingYear).clamp(1, 35);
    final calFactor = seedStatus == SeedStatus.nonCertified ? 0.75 : 1.0;

    final isSplit3 = soilType == SoilType.sandy ||
        soilType == SoilType.peat ||
        topography == Topography.hilly;
    final appsPerYear = ageYears <= 3 ? 3 : (isSplit3 ? 3 : 2);

    String stageLabel;
    Map<FertilizerCode, double> baseYearlyDose;
    double baseTargetTon;

    if (ageYears <= 3) {
      stageLabel = 'TBM (Umur $ageYears Thn)';
      baseTargetTon = 0.0;
      baseYearlyDose = {
        FertilizerCode.urea: 1.00,
        FertilizerCode.rp: 0.80,
        FertilizerCode.mop: 1.00,
        FertilizerCode.dolomit: 0.60,
        FertilizerCode.borate: 0.05,
      };
    } else if (ageYears <= 8) {
      stageLabel = 'TM Muda (Umur $ageYears Thn)';
      baseTargetTon = switch (landClass) {
        LandClass.s1 => 22.0,
        LandClass.s2 => 19.0,
        LandClass.s3 => 16.0,
        LandClass.gambut => 17.0,
      };
      baseYearlyDose = {
        FertilizerCode.urea: 2.00,
        FertilizerCode.rp: 1.25,
        FertilizerCode.mop: 2.25,
        FertilizerCode.dolomit: 1.00,
        FertilizerCode.borate: 0.10,
      };
    } else if (ageYears <= 20) {
      stageLabel = 'TM Prima (Umur $ageYears Thn)';
      baseTargetTon = switch (landClass) {
        LandClass.s1 => 30.0,
        LandClass.s2 => 26.0,
        LandClass.s3 => 22.0,
        LandClass.gambut => 23.0,
      };
      baseYearlyDose = {
        FertilizerCode.urea: 2.50,
        FertilizerCode.rp: 1.50,
        FertilizerCode.mop: 3.00,
        FertilizerCode.dolomit: 1.25,
        FertilizerCode.borate: 0.10,
      };
    } else {
      stageLabel = 'TM Tua (Umur $ageYears Thn)';
      baseTargetTon = switch (landClass) {
        LandClass.s1 => 24.0,
        LandClass.s2 => 21.0,
        LandClass.s3 => 18.0,
        LandClass.gambut => 19.0,
      };
      baseYearlyDose = {
        FertilizerCode.urea: 2.00,
        FertilizerCode.rp: 1.25,
        FertilizerCode.mop: 2.50,
        FertilizerCode.dolomit: 1.00,
        FertilizerCode.borate: 0.08,
      };
    }

    final lines = <FertilizerPlanLine>[];
    for (final entry in baseYearlyDose.entries) {
      final code = entry.key;
      // Gambut tidak perlu dolomit standar dalam jumlah besar jika pH dikelola khusus, tetap beri minimal
      final landMultiplier = (landClass == LandClass.s3) ? 1.10 : 1.0;
      final effectiveCal = (code == FertilizerCode.borate) ? 1.0 : calFactor;
      final yearlyKg =
          double.parse((entry.value * landMultiplier * effectiveCal).toStringAsFixed(2));
      final perAppKg =
          double.parse((yearlyKg / appsPerYear).toStringAsFixed(2));
      final bagsPerApp = ((perAppKg * totalPalms) / code.bagWeightKg).ceil();
      final totalBags = bagsPerApp * appsPerYear;

      lines.add(
        FertilizerPlanLine(
          code: code,
          yearlyKgPerPalm: yearlyKg,
          perAppKgPerPalm: perAppKg,
          bagsPerApplication: bagsPerApp < 1 ? 1 : bagsPerApp,
          totalYearlyBags: totalBags < 1 ? 1 : totalBags,
        ),
      );
    }

    return PmhPlanResult(
      landClass: landClass,
      ageYears: ageYears,
      ageStageLabel: stageLabel,
      applicationsPerYear: appsPerYear,
      calibrationFactor: calFactor,
      targetYieldTonHaYr: baseTargetTon * calFactor,
      lines: lines,
    );
  }

  /// Penjaga Jeda 14 Hari antara Dolomit (alkalis) dan Urea/ZA/RP/SP36.
  String? checkIncompatibility({
    required FertilizerCode proposed,
    required DateTime proposedDate,
    required List<({FertilizerCode code, DateTime date})> recentHistory,
  }) {
    const alkaline = {FertilizerCode.dolomit};
    const sensitive = {
      FertilizerCode.urea,
      FertilizerCode.za,
      FertilizerCode.rp,
      FertilizerCode.sp36,
    };

    for (final item in recentHistory) {
      final diffDays = proposedDate.difference(item.date).inDays.abs();
      if (diffDays < 14) {
        final conflictA = alkaline.contains(proposed) && sensitive.contains(item.code);
        final conflictB = sensitive.contains(proposed) && alkaline.contains(item.code);
        if (conflictA || conflictB) {
          final sisaHari = 14 - diffDays;
          return 'PERINGATAN JEDA KIMIA: ${item.code.displayName} baru ditebar $diffDays hari lalu. '
              'Tunggu $sisaHari hari lagi agar tidak terjadi penguapan amonia / pengikatan fosfat.';
        }
      }
    }
    return null;
  }

  /// Konversi substitusi pupuk tunggal (Urea <-> ZA, RP <-> SP36).
  ({double targetKgPerPalm, int totalBags, String nutrientInfo}) convertSingle({
    required FertilizerCode source,
    required FertilizerCode target,
    required double sourceKgPerPalm,
    required int totalPalms,
  }) {
    double ratio = 1.0;
    String info = 'Hara setara';
    if (source.n > 0 && target.n > 0) {
      ratio = source.n / target.n;
      info = 'Nitrogen (N) terjaga ${(sourceKgPerPalm * source.n).toStringAsFixed(2)} kg/pokok';
    } else if (source.p > 0 && target.p > 0) {
      ratio = source.p / target.p;
      info = 'Fosfat (P2O5) terjaga ${(sourceKgPerPalm * source.p).toStringAsFixed(2)} kg/pokok';
    }
    final targetKg = sourceKgPerPalm * ratio;
    final bags = ((targetKg * totalPalms) / target.bagWeightKg).ceil();
    return (targetKgPerPalm: targetKg, totalBags: bags < 1 ? 1 : bags, nutrientInfo: info);
  }

  /// Konversi ke NPK Majemuk tanpa kelebihan salah satu unsur hara.
  ({
    double npkKgPerPalm,
    int npkBags,
    Map<FertilizerCode, ({double kgPerPalm, int bags})> topUps,
  }) convertToCompound({
    required Map<FertilizerCode, double> targetStraightPerApp,
    required FertilizerCode npkCode,
    required int totalPalms,
  }) {
    final reqN = (targetStraightPerApp[FertilizerCode.urea] ?? 0) * 0.46;
    final reqP = (targetStraightPerApp[FertilizerCode.rp] ?? 0) * 0.28;
    final reqK = (targetStraightPerApp[FertilizerCode.mop] ?? 0) * 0.60;
    final reqMg = (targetStraightPerApp[FertilizerCode.dolomit] ?? 0) * 0.18;

    final candidates = <double>[];
    if (npkCode.n > 0 && reqN > 0) candidates.add(reqN / npkCode.n);
    if (npkCode.p > 0 && reqP > 0) candidates.add(reqP / npkCode.p);
    if (npkCode.k > 0 && reqK > 0) candidates.add(reqK / npkCode.k);
    if (npkCode.mg > 0 && reqMg > 0) candidates.add(reqMg / npkCode.mg);

    final npkKg = candidates.isEmpty
        ? 0.0
        : candidates.reduce((a, b) => a < b ? a : b);
    final npkBags = ((npkKg * totalPalms) / npkCode.bagWeightKg).ceil();

    final topUps = <FertilizerCode, ({double kgPerPalm, int bags})>{};

    final remN = (reqN - npkKg * npkCode.n).clamp(0.0, 99.0);
    if (remN > 0.03) {
      final kg = remN / 0.46;
      topUps[FertilizerCode.urea] = (
        kgPerPalm: kg,
        bags: ((kg * totalPalms) / 50.0).ceil(),
      );
    }

    final remP = (reqP - npkKg * npkCode.p).clamp(0.0, 99.0);
    if (remP > 0.03) {
      final kg = remP / 0.28;
      topUps[FertilizerCode.rp] = (
        kgPerPalm: kg,
        bags: ((kg * totalPalms) / 50.0).ceil(),
      );
    }

    final remK = (reqK - npkKg * npkCode.k).clamp(0.0, 99.0);
    if (remK > 0.03) {
      final kg = remK / 0.60;
      topUps[FertilizerCode.mop] = (
        kgPerPalm: kg,
        bags: ((kg * totalPalms) / 50.0).ceil(),
      );
    }

    final remMg = (reqMg - npkKg * npkCode.mg).clamp(0.0, 99.0);
    if (remMg > 0.03) {
      final kg = remMg / 0.18;
      topUps[FertilizerCode.dolomit] = (
        kgPerPalm: kg,
        bags: ((kg * totalPalms) / 50.0).ceil(),
      );
    }

    return (
      npkKgPerPalm: npkKg,
      npkBags: npkBags < 1 ? 1 : npkBags,
      topUps: topUps,
    );
  }
}
