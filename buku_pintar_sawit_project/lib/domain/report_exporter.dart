import 'dart:convert';
import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../data/local_db.dart';

class ReportExporter {
  const ReportExporter();

  static String formatIdr(int amount) {
    final neg = amount < 0;
    final s = amount.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return '${neg ? "-Rp " : "Rp "}$buf';
  }

  Future<void> sharePdfReport({
    required FarmBlockModel block,
    required List<Map<String, dynamic>> harvests,
    required List<Map<String, dynamic>> cashbook,
  }) async {
    final doc = pw.Document();
    final totalBunches = harvests.fold<int>(
      0,
      (s, h) => s + (h['bunches_count'] as num).toInt(),
    );
    final totalKg = harvests.fold<double>(
      0.0,
      (s, h) => s + (h['total_weight_kg'] as num).toDouble(),
    );
    final avgBjr = totalBunches > 0 ? totalKg / totalBunches : 0.0;

    final income = cashbook
        .where((c) => c['entry_type'] == 'income')
        .fold<int>(0, (s, c) => s + (c['amount_idr'] as num).toInt());
    final expense = cashbook
        .where((c) => c['entry_type'] != 'income')
        .fold<int>(0, (s, c) => s + (c['amount_idr'] as num).toInt());
    final net = income - expense;
    final hppPerKg = totalKg > 0 ? expense / totalKg : 0.0;

    const forest = PdfColor.fromInt(0xFF1B4332);
    const light = PdfColor.fromInt(0xFFE9F5EE);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: forest,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'LAPORAN PANEN & BUKU KAS KEBUN SAWIT',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Blok: ${block.name} (${block.areaHa.toStringAsFixed(2)} ha, ${block.totalPalms} pokok, Tanam ${block.plantingYear})',
                  style: const pw.TextStyle(color: PdfColors.white, fontSize: 9.5),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: light,
              border: pw.Border.all(color: PdfColors.grey400),
              borderRadius: pw.BorderRadius.circular(5),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Total Panen: ${totalKg.toStringAsFixed(0)} kg ($totalBunches jjg)'),
                pw.Text('BJR Rata2: ${avgBjr.toStringAsFixed(2)} kg'),
                pw.Text('HPP: Rp ${hppPerKg.toStringAsFixed(0)}/kg'),
                pw.Text('Kas Bersih: ${formatIdr(net)}'),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          pw.Text(
            '1. Rincian Catatan Panen',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: forest),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            headerDecoration: const pw.BoxDecoration(color: forest),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headers: ['Tanggal', 'Janjang', 'Berat (kg)', 'BJR (kg)', 'Harga/kg', 'Total'],
            data: harvests
                .map(
                  (h) => [
                    h['harvest_date'].toString(),
                    h['bunches_count'].toString(),
                    (h['total_weight_kg'] as num).toStringAsFixed(1),
                    (h['bjr_kg'] as num).toStringAsFixed(2),
                    formatIdr((h['price_per_kg_idr'] as num).toInt()),
                    formatIdr((h['gross_revenue_idr'] as num).toInt()),
                  ],
                )
                .toList(),
          ),
          pw.SizedBox(height: 14),
          pw.Text(
            '2. Rincian Buku Kas',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: forest),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            headerDecoration: const pw.BoxDecoration(color: forest),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headers: ['Tanggal', 'Kategori', 'Keterangan', 'Masuk', 'Keluar'],
            data: cashbook
                .map(
                  (c) => [
                    c['entry_date'].toString(),
                    c['category'].toString(),
                    (c['notes'] ?? '-').toString(),
                    c['entry_type'] == 'income'
                        ? formatIdr((c['amount_idr'] as num).toInt())
                        : '-',
                    c['entry_type'] != 'income'
                        ? formatIdr((c['amount_idr'] as num).toInt())
                        : '-',
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd').format(DateTime.now());
    final file = File(p.join(dir.path, 'Laporan_Sawit_$stamp.pdf'));
    await file.writeAsBytes(bytes, flush: true);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/pdf')],
      subject: 'Laporan Panen & Kas Sawit ($stamp)',
    );
  }

  Future<void> shareHarvestCsv(List<Map<String, dynamic>> harvests) async {
    final buf = StringBuffer('﻿Tanggal,Janjang,Berat (kg),BJR (kg),Harga/kg,Pendapatan Kotor
');
    for (final h in harvests) {
      buf.writeln(
        '${h['harvest_date']},${h['bunches_count']},${h['total_weight_kg']},${(h['bjr_kg'] as num).toStringAsFixed(2)},${h['price_per_kg_idr']},${h['gross_revenue_idr']}',
      );
    }
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd').format(DateTime.now());
    final file = File(p.join(dir.path, 'Data_Panen_Sawit_$stamp.csv'));
    await file.writeAsString(buf.toString(), flush: true);
    await Share.shareXFiles([XFile(file.path, mimeType: 'text/csv')]);
  }

  Future<void> shareGeoJson(FarmBlockModel block) async {
    final geo = {
      'type': 'FeatureCollection',
      'features': [
        {
          'type': 'Feature',
          'geometry': {
            'type': 'Point',
            'coordinates': [block.centerLng, block.centerLat],
          },
          'properties': {
            'name': block.name,
            'area_ha': block.areaHa,
            'planting_year': block.plantingYear,
            'total_palms': block.totalPalms,
            'sph': block.sph,
            'soil_type': block.soilType,
            'topography': block.topography,
          },
        }
      ],
    };
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'Peta_Blok_Sawit.geojson'));
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(geo),
      flush: true,
    );
    await Share.shareXFiles([XFile(file.path, mimeType: 'application/geo+json')]);
  }
}
