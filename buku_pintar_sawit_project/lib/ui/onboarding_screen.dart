import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../data/local_db.dart';
import '../domain/pmh_engine.dart';
import '../theme/field_theme.dart';

class BlockOnboardingScreen extends StatefulWidget {
  const BlockOnboardingScreen({
    super.key,
    this.existingBlock,
    required this.onSaved,
  });

  final FarmBlockModel? existingBlock;
  final VoidCallback onSaved;

  @override
  State<BlockOnboardingScreen> createState() => _BlockOnboardingScreenState();
}

class _BlockOnboardingScreenState extends State<BlockOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _areaCtrl;
  late final TextEditingController _yearCtrl;
  late final TextEditingController _palmsCtrl;

  String _soilType = 'pmk';
  String _topography = 'flat';
  String _seedStatus = 'non_certified';
  double _lat = 0.5071;
  double _lng = 101.4478;
  bool _fetchingGps = false;
  String? _gpsText;

  @override
  void initState() {
    super.initState();
    final b = widget.existingBlock;
    _nameCtrl = TextEditingController(text: b?.name ?? 'Blok Utama');
    _areaCtrl = TextEditingController(text: b != null ? b.areaHa.toString() : '2.0');
    _yearCtrl = TextEditingController(text: b != null ? b.plantingYear.toString() : '2017');
    _palmsCtrl = TextEditingController(text: b != null ? b.totalPalms.toString() : '272');
    if (b != null) {
      _soilType = b.soilType;
      _topography = b.topography;
      _seedStatus = b.seedStatus;
      _lat = b.centerLat;
      _lng = b.centerLng;
      _gpsText = 'Koordinat tersimpan: ${_lat.toStringAsFixed(5)}, ${_lng.toStringAsFixed(5)}';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _areaCtrl.dispose();
    _yearCtrl.dispose();
    _palmsCtrl.dispose();
    super.dispose();
  }

  Future<void> _getGps() async {
    setState(() {
      _fetchingGps = true;
      _gpsText = 'Mencari sinyal GPS...';
    });
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        setState(() => _gpsText = 'Izin GPS ditolak.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
        _gpsText = 'GPS Terkunci: ${_lat.toStringAsFixed(5)}, ${_lng.toStringAsFixed(5)}';
      });
    } catch (_) {
      setState(() => _gpsText = 'Gagal mengunci GPS; memakai koordinat default.');
    } finally {
      if (mounted) setState(() => _fetchingGps = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final block = FarmBlockModel(
      id: widget.existingBlock?.id ?? 'block-utama-01',
      name: _nameCtrl.text.trim(),
      areaHa: double.parse(_areaCtrl.text.trim().replaceAll(',', '.')),
      plantingYear: int.parse(_yearCtrl.text.trim()),
      totalPalms: int.parse(_palmsCtrl.text.trim()),
      soilType: _soilType,
      topography: _topography,
      seedStatus: _seedStatus,
      centerLat: _lat,
      centerLng: _lng,
    );
    await LocalDatabase.instance.saveBlock(block);
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingBlock == null ? 'Daftarkan Kebun Anda' : 'Ubah Data Blok Kebun'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '1. Titik Lokasi GPS Kebun',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        side: const BorderSide(color: FieldColors.brandForest, width: 1.5),
                      ),
                      onPressed: _fetchingGps ? null : _getGps,
                      icon: const Icon(Icons.my_location),
                      label: Text(_fetchingGps ? 'Mengunci GPS...' : 'Ambil Titik GPS Sekarang'),
                    ),
                    if (_gpsText != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _gpsText!,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: FieldColors.brandForest,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Nama Blok Kebun'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _areaCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Luas (ha)'),
                    validator: (v) {
                      final n = double.tryParse((v ?? '').replaceAll(',', '.'));
                      return (n == null || n <= 0) ? 'Harus > 0' : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _yearCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Tahun Tanam'),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      return (n == null || n < 1990 || n > DateTime.now().year)
                          ? 'Tidak valid'
                          : null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _palmsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Total Pokok Hidup'),
              validator: (v) {
                final n = int.tryParse(v ?? '');
                return (n == null || n <= 0) ? 'Harus > 0' : null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _soilType,
              decoration: const InputDecoration(labelText: 'Jenis Tanah'),
              items: const [
                DropdownMenuItem(value: 'mineral_fertile', child: Text('Mineral Subur / Aluvial')),
                DropdownMenuItem(value: 'pmk', child: Text('Tanah Kuning / Merah (PMK)')),
                DropdownMenuItem(value: 'sandy', child: Text('Tanah Berpasir')),
                DropdownMenuItem(value: 'peat', child: Text('Lahan Gambut')),
              ],
              onChanged: (v) => setState(() => _soilType = v ?? 'pmk'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _topography,
              decoration: const InputDecoration(labelText: 'Topografi Lahan'),
              items: const [
                DropdownMenuItem(value: 'flat', child: Text('Datar (<8%)')),
                DropdownMenuItem(value: 'undulating', child: Text('Bergelombang (8-15%)')),
                DropdownMenuItem(value: 'hilly', child: Text('Berbukit (>15%)')),
              ],
              onChanged: (v) => setState(() => _topography = v ?? 'flat'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _seedStatus,
              decoration: const InputDecoration(labelText: 'Asal Bahan Tanam'),
              items: const [
                DropdownMenuItem(value: 'certified', child: Text('Bibit Unggul Bersertifikat')),
                DropdownMenuItem(value: 'non_certified', child: Text('Non-Sertifikat / Tidak Tahu')),
              ],
              onChanged: (v) => setState(() => _seedStatus = v ?? 'non_certified'),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _submit,
              child: const Text('SIMPAN & BUKA BUKU PINTAR SAWIT'),
            ),
          ],
        ),
      ),
    );
  }
}
