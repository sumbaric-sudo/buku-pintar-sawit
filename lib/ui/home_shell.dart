import 'package:flutter/material.dart';

import '../data/local_db.dart';
import '../domain/doctor_sawit_engine.dart';
import '../domain/pmh_engine.dart';
import '../domain/report_exporter.dart';
import '../domain/weather_service.dart';
import '../theme/field_theme.dart';
import 'onboarding_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.block,
    required this.onBlockUpdated,
  });

  final FarmBlockModel block;
  final VoidCallback onBlockUpdated;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  List<Map<String, dynamic>> _harvests = [];
  List<Map<String, dynamic>> _fertApps = [];
  List<Map<String, dynamic>> _cashbook = [];
  List<Map<String, dynamic>> _diagnoses = [];
  WeatherSummary? _weather;

  // Harvest form controllers
  final _bunchesCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _priceCtrl = TextEditingController(text: '2850');
  final _wageCtrl = TextEditingController(text: '0');

  // Fertilizer semester & converter state
  int _selectedSemester = 1;
  bool _isCompoundMode = false;
  FertilizerCode _srcSingle = FertilizerCode.urea;
  FertilizerCode _dstSingle = FertilizerCode.za;
  FertilizerCode _selectedNpk = FertilizerCode.npk136274;

  // Doctor Sawit state
  int _selectedCaseIdx = 0;
  final Set<int> _checkedEvidence = {};

  @override
  void initState() {
    super.initState();
    _reloadAll();
  }

  @override
  void dispose() {
    _bunchesCtrl.dispose();
    _weightCtrl.dispose();
    _priceCtrl.dispose();
    _wageCtrl.dispose();
    super.dispose();
  }

  Future<void> _reloadAll() async {
    final db = LocalDatabase.instance;
    final h = await db.getHarvests(widget.block.id);
    final f = await db.getFertilizerApplications(widget.block.id);
    final c = await db.getCashbook(widget.block.id);
    final d = await db.getDiagnoses(widget.block.id);
    final w = await const WeatherGatekeeperService().fetch7DayForecast(
      lat: widget.block.centerLat,
      lng: widget.block.centerLng,
    );
    if (!mounted) return;
    setState(() {
      _harvests = h;
      _fertApps = f;
      _cashbook = c;
      _diagnoses = d;
      _weather = w;
    });
  }

  SoilType _parseSoil(String s) => switch (s) {
        'mineral_fertile' => SoilType.mineralFertile,
        'sandy' => SoilType.sandy,
        'peat' => SoilType.peat,
        _ => SoilType.pmk,
      };

  Topography _parseTopo(String t) => switch (t) {
        'undulating' => Topography.undulating,
        'hilly' => Topography.hilly,
        _ => Topography.flat,
      };

  SeedStatus _parseSeed(String s) =>
      s == 'certified' ? SeedStatus.certified : SeedStatus.nonCertified;

  @override
  Widget build(BuildContext context) {
    final pmhPlan = const SmartPmhEngine().calculatePlan(
      plantingYear: widget.block.plantingYear,
      currentYear: DateTime.now().year,
      totalPalms: widget.block.totalPalms,
      soilType: _parseSoil(widget.block.soilType),
      topography: _parseTopo(widget.block.topography),
      seedStatus: _parseSeed(widget.block.seedStatus),
    );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Buku Pintar Sawit',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            Text(
              '${widget.block.name} • ${widget.block.areaHa.toStringAsFixed(1)} ha (${widget.block.totalPalms} pokok)',
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ubah Data Blok',
            icon: const Icon(Icons.edit_location_alt_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BlockOnboardingScreen(
                    existingBlock: widget.block,
                    onSaved: () {
                      Navigator.of(context).pop();
                      widget.onBlockUpdated();
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _buildHarvestTab(pmhPlan),
          _buildFertilizerTab(pmhPlan),
          _buildDoctorTab(),
          _buildCashbookTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.agriculture), label: 'Panen'),
          NavigationDestination(icon: Icon(Icons.grass), label: 'Pupuk PMH'),
          NavigationDestination(icon: Icon(Icons.medical_services_outlined), label: 'Dokter v1.9'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet), label: 'Kas & PDF'),
        ],
      ),
    );
  }

  // TAB 1: BERANDA & PANEN
  Widget _buildHarvestTab(PmhPlanResult pmhPlan) {
    final totalBunches = _harvests.fold<int>(
      0,
      (s, h) => s + (h['bunches_count'] as num).toInt(),
    );
    final totalKg = _harvests.fold<double>(
      0.0,
      (s, h) => s + (h['total_weight_kg'] as num).toDouble(),
    );
    final avgBjr = totalBunches > 0 ? totalKg / totalBunches : 0.0;

    final income = _cashbook
        .where((c) => c['entry_type'] == 'income')
        .fold<int>(0, (s, c) => s + (c['amount_idr'] as num).toInt());
    final expense = _cashbook
        .where((c) => c['entry_type'] != 'income')
        .fold<int>(0, (s, c) => s + (c['amount_idr'] as num).toInt());
    final netCash = income - expense;
    final hppPerKg = totalKg > 0 ? expense / totalKg : 0.0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_weather != null)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _weather!.isWarning ? FieldColors.lightAmber : FieldColors.lightForest,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _weather!.isWarning ? FieldColors.alertAmber : FieldColors.brandForest,
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cuaca Kebun: ${_weather!.statusLabel}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _weather!.isWarning ? FieldColors.alertAmber : FieldColors.brandForest,
                  ),
                ),
                const SizedBox(height: 4),
                Text(_weather!.adviceText, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),

        // KPI Grid 2x2
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                'Total Panen',
                '${totalKg.toStringAsFixed(0)} kg',
                'Target PMH: ${pmhPlan.targetYieldTonHaYr.toStringAsFixed(1)} t/ha/thn',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _kpiCard(
                'BJR Rata-Rata',
                '${avgBjr.toStringAsFixed(2)} kg',
                '$totalBunches janjang tercatat',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                'HPP / kg TBS',
                'Rp ${hppPerKg.toStringAsFixed(0)}/kg',
                'Biaya: ${ReportExporter.formatIdr(expense)}',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _kpiCard(
                'Kas Bersih',
                ReportExporter.formatIdr(netCash),
                'Masuk: ${ReportExporter.formatIdr(income)}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Quick Harvest Entry Form
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Catat Panen Cepat (<30 Detik)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _bunchesCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Janjang'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Berat TBS (kg)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Harga/kg (Rp)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _wageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Upah Panen (Rp)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    final bunches = int.tryParse(_bunchesCtrl.text.trim()) ?? 0;
                    final weight = double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.')) ?? 0;
                    final price = int.tryParse(_priceCtrl.text.trim()) ?? 0;
                    final wage = int.tryParse(_wageCtrl.text.trim()) ?? 0;
                    if (bunches <= 0 || weight <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Isi jumlah janjang dan berat TBS terlebih dahulu.')),
                      );
                      return;
                    }
                    await LocalDatabase.instance.insertHarvestAndCashbook(
                      blockId: widget.block.id,
                      harvestDate: DateTime.now(),
                      bunches: bunches,
                      weightKg: weight,
                      pricePerKgIdr: price,
                      harvestWageIdr: wage,
                    );
                    _bunchesCtrl.clear();
                    _weightCtrl.clear();
                    await _reloadAll();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Panen tersimpan ke HP & Buku Kas.')),
                    );
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('SIMPAN PANEN & MASUKKAN KE KAS'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        const Text(
          'Riwayat Panen Terbaru',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (_harvests.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Belum ada catatan panen.'),
            ),
          )
        else
          ..._harvests.map((h) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  title: Text(
                    '${h['harvest_date']}  •  ${(h['total_weight_kg'] as num).toStringAsFixed(0)} kg (${h['bunches_count']} jjg)',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'BJR: ${(h['bjr_kg'] as num).toStringAsFixed(2)} kg  •  '
                    'Total: ${ReportExporter.formatIdr((h['gross_revenue_idr'] as num).toInt())}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: FieldColors.dangerCrimson),
                    onPressed: () async {
                      await LocalDatabase.instance.deleteHarvest(h['id'] as String);
                      await _reloadAll();
                    },
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _kpiCard(String title, String val, String sub) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 12, color: FieldColors.textSecondary)),
            const SizedBox(height: 4),
            Text(
              val,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: FieldColors.brandForest,
              ),
            ),
            const SizedBox(height: 2),
            Text(sub, style: const TextStyle(fontSize: 11.5, color: FieldColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  // TAB 2: JADWAL PUPUK PMH & KALKULATOR KIOS
  Widget _buildFertilizerTab(PmhPlanResult pmhPlan) {
    final semCount = pmhPlan.applicationsPerYear;
    if (_selectedSemester > semCount) _selectedSemester = 1;

    final recentHistory = _fertApps
        .map(
          (a) => (
            code: FertilizerCode.fromDb(a['fertilizer_code'] as String),
            date: DateTime.tryParse(a['applied_date'] as String) ?? DateTime.now(),
          ),
        )
        .toList();

    final targetMap = <FertilizerCode, double>{
      for (final l in pmhPlan.lines) l.code: l.perAppKgPerPalm,
    };

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: FieldColors.lightForest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: FieldColors.brandForest, width: 1.5),
          ),
          child: Text(
            'Kelas Lahan ${SmartPmhEngine.landClassLabel(pmhPlan.landClass)} • ${pmhPlan.ageStageLabel} • '
            'Kalibrasi ${(pmhPlan.calibrationFactor * 100).toInt()}%',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: FieldColors.brandForest,
            ),
          ),
        ),
        const SizedBox(height: 12),

        SegmentedButton<int>(
          segments: List.generate(
            semCount,
            (i) => ButtonSegment(
              value: i + 1,
              label: Text(semCount == 3 ? 'Aplikasi ${i + 1}/3' : 'Semester ${i + 1}'),
            ),
          ),
          selected: {_selectedSemester},
          onSelectionChanged: (s) => setState(() => _selectedSemester = s.first),
        ),
        const SizedBox(height: 14),

        ...pmhPlan.lines.map((line) {
          final appliedBags = _fertApps
              .where(
                (a) =>
                    (a['semester'] as num).toInt() == _selectedSemester &&
                    a['fertilizer_code'] == line.code.dbCode,
              )
              .fold<int>(0, (s, a) => s + (a['bags_used'] as num).toInt());

          final conflictMsg = const SmartPmhEngine().checkIncompatibility(
            proposed: line.code,
            proposedDate: DateTime.now(),
            recentHistory: recentHistory,
          );

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            line.code.displayName,
                            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                        Text(
                          '$appliedBags / ${line.bagsPerApplication} sak',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: FieldColors.brandForest,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dosis: ${line.perAppKgPerPalm.toStringAsFixed(2)} kg/pokok • '
                      'Total: ${(line.perAppKgPerPalm * widget.block.totalPalms).toStringAsFixed(0)} kg',
                      style: const TextStyle(color: FieldColors.textSecondary),
                    ),
                    if (conflictMsg != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: FieldColors.lightCrimson,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: FieldColors.dangerCrimson),
                        ),
                        child: Text(
                          conflictMsg,
                          style: const TextStyle(
                            fontSize: 12,
                            color: FieldColors.dangerCrimson,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: () => _recordFertilizerDialog(line),
                      child: const Text('Tandai Selesai Dipupuk'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),

        const Divider(height: 28),
        const Text(
          'Kalkulator Konversi Pupuk Kios',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Ganti Pupuk Tunggal')),
            ButtonSegment(value: true, label: Text('Ganti ke Majemuk NPK')),
          ],
          selected: {_isCompoundMode},
          onSelectionChanged: (s) => setState(() => _isCompoundMode = s.first),
        ),
        const SizedBox(height: 12),
        if (!_isCompoundMode)
          _buildSingleConverterCard(targetMap)
        else
          _buildCompoundConverterCard(targetMap),
      ],
    );
  }

  Widget _buildSingleConverterCard(Map<FertilizerCode, double> targetMap) {
    final validTargets = _srcSingle == FertilizerCode.urea
        ? [FertilizerCode.za]
        : _srcSingle == FertilizerCode.za
            ? [FertilizerCode.urea]
            : _srcSingle == FertilizerCode.rp
                ? [FertilizerCode.sp36]
                : [FertilizerCode.rp];
    if (!validTargets.contains(_dstSingle)) _dstSingle = validTargets.first;

    final dose = targetMap[_srcSingle] ?? 1.0;
    final res = const SmartPmhEngine().convertSingle(
      source: _srcSingle,
      target: _dstSingle,
      sourceKgPerPalm: dose,
      totalPalms: widget.block.totalPalms,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<FertilizerCode>(
              value: _srcSingle,
              decoration: const InputDecoration(labelText: 'Pupuk Jadwal Kosong'),
              items: const [
                DropdownMenuItem(value: FertilizerCode.urea, child: Text('Urea (46% N)')),
                DropdownMenuItem(value: FertilizerCode.za, child: Text('ZA (21% N)')),
                DropdownMenuItem(value: FertilizerCode.rp, child: Text('Rock Phosphate (28% P2O5)')),
                DropdownMenuItem(value: FertilizerCode.sp36, child: Text('SP-36 (36% P2O5)')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _srcSingle = v);
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<FertilizerCode>(
              value: _dstSingle,
              decoration: const InputDecoration(labelText: 'Pengganti di Kios'),
              items: validTargets
                  .map((c) => DropdownMenuItem(value: c, child: Text(c.displayName)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _dstSingle = v);
              },
            ),
            const SizedBox(height: 12),
            Text(
              'Dosis Pengganti: ${res.targetKgPerPalm.toStringAsFixed(2)} kg/pokok (${res.totalBags} sak)',
              style: const TextStyle(fontWeight: FontWeight.w800, color: FieldColors.brandForest),
            ),
            Text(res.nutrientInfo, style: const TextStyle(fontSize: 12.5)),
          ],
        ),
      ),
    );
  }

  Widget _buildCompoundConverterCard(Map<FertilizerCode, double> targetMap) {
    final res = const SmartPmhEngine().convertToCompound(
      targetStraightPerApp: targetMap,
      npkCode: _selectedNpk,
      totalPalms: widget.block.totalPalms,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<FertilizerCode>(
              value: _selectedNpk,
              decoration: const InputDecoration(labelText: 'Formula NPK di Kios'),
              items: const [
                DropdownMenuItem(value: FertilizerCode.npk136274, child: Text('NPK 13-6-27-4')),
                DropdownMenuItem(value: FertilizerCode.npk1212172, child: Text('NPK 12-12-17-2')),
                DropdownMenuItem(value: FertilizerCode.npk151564, child: Text('NPK 15-15-6-4')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _selectedNpk = v);
              },
            ),
            const SizedBox(height: 12),
            Text(
              '1. ${_selectedNpk.displayName}: ${res.npkKgPerPalm.toStringAsFixed(2)} kg/pokok (${res.npkBags} sak)',
              style: const TextStyle(fontWeight: FontWeight.w800, color: FieldColors.brandForest),
            ),
            const SizedBox(height: 6),
            const Text('Tambahan Penutup Kekurangan Hara:', style: TextStyle(fontWeight: FontWeight.w700)),
            ...res.topUps.entries.map(
              (e) => Text(
                '• ${e.key.displayName}: ${e.value.kgPerPalm.toStringAsFixed(2)} kg/pokok (${e.value.bags} sak)',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _recordFertilizerDialog(FertilizerPlanLine line) async {
    final bagsCtrl = TextEditingController(text: line.bagsPerApplication.toString());
    final costCtrl = TextEditingController(text: '0');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Catat ${line.code.displayName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: bagsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Jumlah Sak Terpakai'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: costCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Total Biaya Pupuk + Upah (Rp)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              final bags = int.tryParse(bagsCtrl.text.trim()) ?? 0;
              final cost = int.tryParse(costCtrl.text.trim()) ?? 0;
              if (bags <= 0) return;
              await LocalDatabase.instance.insertFertilizerAndCashbook(
                blockId: widget.block.id,
                semester: _selectedSemester,
                fertilizerCode: line.code.dbCode,
                displayName: line.code.displayName,
                bagsUsed: bags,
                totalKg: bags * line.code.bagWeightKg,
                totalCostIdr: cost,
                appliedDate: DateTime.now(),
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
              await _reloadAll();
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  // TAB 3: DOKTER SAWIT V1.9
  Widget _buildDoctorTab() {
    final currentCase = DoctorSawitCatalog.cases[_selectedCaseIdx];
    var score = currentCase.baseScore;
    for (final idx in _checkedEvidence) {
      if (idx < currentCase.evidenceChecks.length) {
        score += currentCase.evidenceChecks[idx].points;
      }
    }
    score = score.clamp(0, 100);

    final isUnlocked = score >= 50;
    final isVerified = score >= 75;
    final statusText = isVerified
        ? 'TERVERIFIKASI ($score%) — Dosis Koreksi Terbuka'
        : isUnlocked
            ? 'HIPOTESIS KUAT ($score%) — Tindakan Terbatas'
            : 'TERKUNCI ($score%) — Lengkapi Bukti Lapangan (<50%)';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<int>(
          value: _selectedCaseIdx,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Pilih Gejala yang Terlihat di Kebun'),
          items: List.generate(
            DoctorSawitCatalog.cases.length,
            (i) => DropdownMenuItem(
              value: i,
              child: Text(
                DoctorSawitCatalog.cases[i].title,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          onChanged: (v) {
            if (v != null) {
              setState(() {
                _selectedCaseIdx = v;
                _checkedEvidence.clear();
              });
            }
          },
        ),
        const SizedBox(height: 12),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dugaan Utama: ${currentCase.suspectedCause}',
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isVerified
                        ? FieldColors.lightForest
                        : isUnlocked
                            ? FieldColors.lightAmber
                            : FieldColors.lightCrimson,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: isVerified
                          ? FieldColors.brandForest
                          : isUnlocked
                              ? FieldColors.alertAmber
                              : FieldColors.dangerCrimson,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Centang Bukti Pengamatan di Pokok:',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                ...List.generate(currentCase.evidenceChecks.length, (i) {
                  final item = currentCase.evidenceChecks[i];
                  return CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _checkedEvidence.contains(i),
                    title: Text('${item.label} (+${item.points}%)', style: const TextStyle(fontSize: 13.5)),
                    onChanged: (val) {
                      setState(() {
                        if (val == true) {
                          _checkedEvidence.add(i);
                        } else {
                          _checkedEvidence.remove(i);
                        }
                      });
                    },
                  );
                }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Langkah Pemeriksaan Terbuka:',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                ...currentCase.openProtocol.map((step) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('• $step'),
                    )),
                const Divider(height: 20),
                Text(
                  isUnlocked
                      ? 'Rekomendasi Tindakan & Dosis Koreksi:'
                      : 'Tindakan & Dosis Koreksi Masih Terkunci (Centang bukti hingga >=50%)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: isUnlocked ? FieldColors.brandForest : FieldColors.dangerCrimson,
                  ),
                ),
                if (isUnlocked) ...[
                  const SizedBox(height: 6),
                  ...currentCase.lockedRemediation.map((step) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('✓ $step', style: const TextStyle(fontWeight: FontWeight.w600)),
                      )),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    final recheck = DateTime.now().add(Duration(days: currentCase.recheckDays));
                    await LocalDatabase.instance.insertDiagnosis(
                      blockId: widget.block.id,
                      symptomTitle: currentCase.title,
                      suspectedCause: currentCase.suspectedCause,
                      confidenceScore: score,
                      statusLabel: statusText,
                      recheckDate: recheck,
                    );
                    await _reloadAll();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Hasil diagnosis tersimpan. Jadwal cek ulang ${currentCase.recheckDays} hari lagi.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: const Text('Simpan Hasil Diagnosis'),
                ),
              ],
            ),
          ),
        ),

        if (_diagnoses.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('Riwayat Diagnosis Tersimpan', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ..._diagnoses.map(
            (d) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  title: Text(d['suspected_cause'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${d['status_label']}
Cek ulang: ${d['recheck_date']}'),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // TAB 4: BUKU KAS, PDF, & EKSPOR
  Widget _buildCashbookTab() {
    const exporter = ReportExporter();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Laporan & Arsip Data Kebun',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () => exporter.sharePdfReport(
                    block: widget.block,
                    harvests: _harvests,
                    cashbook: _cashbook,
                  ),
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('Kirim Laporan Bulanan PDF (WA)'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => exporter.shareHarvestCsv(_harvests),
                        icon: const Icon(Icons.table_chart),
                        label: const Text('Ekspor CSV'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => exporter.shareGeoJson(widget.block),
                        icon: const Icon(Icons.map_outlined),
                        label: const Text('Peta GeoJSON'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Mutasi Buku Kas', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            TextButton.icon(
              onPressed: _addManualCashDialog,
              icon: const Icon(Icons.add),
              label: const Text('Catat Kas'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (_cashbook.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Belum ada transaksi buku kas.'),
            ),
          )
        else
          ..._cashbook.map((c) {
            final isIncome = c['entry_type'] == 'income';
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isIncome ? FieldColors.lightForest : FieldColors.lightCrimson,
                    child: Icon(
                      isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                      color: isIncome ? FieldColors.brandForest : FieldColors.dangerCrimson,
                    ),
                  ),
                  title: Text(c['category'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${c['entry_date']} • ${c['notes'] ?? '-'}'),
                  trailing: Text(
                    '${isIncome ? "+" : "-"}${ReportExporter.formatIdr((c['amount_idr'] as num).toInt())}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: isIncome ? FieldColors.brandForest : FieldColors.dangerCrimson,
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Future<void> _addManualCashDialog() async {
    String type = 'expense';
    final catCtrl = TextEditingController(text: 'Perawatan Piringan / Pruning');
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Tambah Transaksi Kas'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'expense', label: Text('Pengeluaran')),
                  ButtonSegment(value: 'income', label: Text('Pemasukan')),
                ],
                selected: {type},
                onSelectionChanged: (s) => setDlgState(() => type = s.first),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: catCtrl,
                decoration: const InputDecoration(labelText: 'Kategori'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Nominal (Rp)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Keterangan'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
                if (amt <= 0) return;
                await LocalDatabase.instance.insertManualCashEntry(
                  blockId: widget.block.id,
                  entryType: type,
                  category: catCtrl.text.trim().isEmpty ? 'Umum' : catCtrl.text.trim(),
                  amountIdr: amt,
                  entryDate: DateTime.now(),
                  notes: noteCtrl.text.trim(),
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
                await _reloadAll();
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
