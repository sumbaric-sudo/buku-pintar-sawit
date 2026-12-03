import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class FarmBlockModel {
  const FarmBlockModel({
    required this.id,
    required this.name,
    required this.areaHa,
    required this.plantingYear,
    required this.totalPalms,
    required this.soilType,
    required this.topography,
    required this.seedStatus,
    required this.centerLat,
    required this.centerLng,
  });

  final String id;
  final String name;
  final double areaHa;
  final int plantingYear;
  final int totalPalms;
  final String soilType;
  final String topography;
  final String seedStatus;
  final double centerLat;
  final double centerLng;

  int get sph => areaHa > 0 ? (totalPalms / areaHa).round() : 0;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'area_ha': areaHa,
        'planting_year': plantingYear,
        'total_palms': totalPalms,
        'soil_type': soilType,
        'topography': topography,
        'seed_status': seedStatus,
        'center_lat': centerLat,
        'center_lng': centerLng,
      };

  factory FarmBlockModel.fromMap(Map<String, dynamic> m) => FarmBlockModel(
        id: m['id'] as String,
        name: m['name'] as String,
        areaHa: (m['area_ha'] as num).toDouble(),
        plantingYear: (m['planting_year'] as num).toInt(),
        totalPalms: (m['total_palms'] as num).toInt(),
        soilType: m['soil_type'] as String,
        topography: m['topography'] as String,
        seedStatus: m['seed_status'] as String,
        centerLat: (m['center_lat'] as num).toDouble(),
        centerLng: (m['center_lng'] as num).toDouble(),
      );
}

class LocalDatabase {
  LocalDatabase._();
  static final LocalDatabase instance = LocalDatabase._();

  static const _uuid = Uuid();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'buku_pintar_sawit_v1.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE farm_blocks (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            area_ha REAL NOT NULL,
            planting_year INTEGER NOT NULL,
            total_palms INTEGER NOT NULL,
            soil_type TEXT NOT NULL,
            topography TEXT NOT NULL,
            seed_status TEXT NOT NULL,
            center_lat REAL NOT NULL,
            center_lng REAL NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE harvest_records (
            id TEXT PRIMARY KEY,
            block_id TEXT NOT NULL,
            harvest_date TEXT NOT NULL,
            bunches_count INTEGER NOT NULL,
            total_weight_kg REAL NOT NULL,
            bjr_kg REAL NOT NULL,
            price_per_kg_idr INTEGER NOT NULL,
            gross_revenue_idr INTEGER NOT NULL,
            notes TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE fertilizer_applications (
            id TEXT PRIMARY KEY,
            block_id TEXT NOT NULL,
            semester INTEGER NOT NULL,
            fertilizer_code TEXT NOT NULL,
            bags_used INTEGER NOT NULL,
            total_kg REAL NOT NULL,
            total_cost_idr INTEGER NOT NULL,
            applied_date TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE cashbook_entries (
            id TEXT PRIMARY KEY,
            block_id TEXT NOT NULL,
            entry_type TEXT NOT NULL,
            category TEXT NOT NULL,
            amount_idr INTEGER NOT NULL,
            entry_date TEXT NOT NULL,
            notes TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE diagnosis_records (
            id TEXT PRIMARY KEY,
            block_id TEXT NOT NULL,
            symptom_title TEXT NOT NULL,
            suspected_cause TEXT NOT NULL,
            confidence_score INTEGER NOT NULL,
            status_label TEXT NOT NULL,
            recheck_date TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  Future<FarmBlockModel?> getFirstBlock() async {
    final db = await database;
    final rows = await db.query('farm_blocks', limit: 1);
    if (rows.isEmpty) return null;
    return FarmBlockModel.fromMap(rows.first);
  }

  Future<void> saveBlock(FarmBlockModel block) async {
    final db = await database;
    await db.insert(
      'farm_blocks',
      block.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertHarvestAndCashbook({
    required String blockId,
    required DateTime harvestDate,
    required int bunches,
    required double weightKg,
    required int pricePerKgIdr,
    required int harvestWageIdr,
    String? notes,
  }) async {
    final db = await database;
    final bjr = bunches > 0 ? weightKg / bunches : 0.0;
    final gross = (weightKg * pricePerKgIdr).round();
    final harvestId = _uuid.v4();
    final dateStr = harvestDate.toIso8601String().split('T').first;

    await db.transaction((txn) async {
      await txn.insert('harvest_records', {
        'id': harvestId,
        'block_id': blockId,
        'harvest_date': dateStr,
        'bunches_count': bunches,
        'total_weight_kg': weightKg,
        'bjr_kg': bjr,
        'price_per_kg_idr': pricePerKgIdr,
        'gross_revenue_idr': gross,
        'notes': notes,
      });

      await txn.insert('cashbook_entries', {
        'id': _uuid.v4(),
        'block_id': blockId,
        'entry_type': 'income',
        'category': 'Penjualan TBS',
        'amount_idr': gross,
        'entry_date': dateStr,
        'notes': 'Panen $bunches jjg (${weightKg.toStringAsFixed(0)} kg)',
      });

      if (harvestWageIdr > 0) {
        await txn.insert('cashbook_entries', {
          'id': _uuid.v4(),
          'block_id': blockId,
          'entry_type': 'expense',
          'category': 'Upah Panen & Langsir',
          'amount_idr': harvestWageIdr,
          'entry_date': dateStr,
          'notes': 'Upah panen $dateStr',
        });
      }
    });
  }

  Future<void> deleteHarvest(String id) async {
    final db = await database;
    await db.delete('harvest_records', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getHarvests(String blockId) async {
    final db = await database;
    return db.query(
      'harvest_records',
      where: 'block_id = ?',
      whereArgs: [blockId],
      orderBy: 'harvest_date DESC, rowid DESC',
    );
  }

  Future<void> insertFertilizerAndCashbook({
    required String blockId,
    required int semester,
    required String fertilizerCode,
    required String displayName,
    required int bagsUsed,
    required double totalKg,
    required int totalCostIdr,
    required DateTime appliedDate,
  }) async {
    final db = await database;
    final dateStr = appliedDate.toIso8601String().split('T').first;
    await db.transaction((txn) async {
      await txn.insert('fertilizer_applications', {
        'id': _uuid.v4(),
        'block_id': blockId,
        'semester': semester,
        'fertilizer_code': fertilizerCode,
        'bags_used': bagsUsed,
        'total_kg': totalKg,
        'total_cost_idr': totalCostIdr,
        'applied_date': dateStr,
      });

      if (totalCostIdr > 0) {
        await txn.insert('cashbook_entries', {
          'id': _uuid.v4(),
          'block_id': blockId,
          'entry_type': 'expense',
          'category': 'Pupuk & Upah Tabur',
          'amount_idr': totalCostIdr,
          'entry_date': dateStr,
          'notes': '$displayName ($bagsUsed sak)',
        });
      }
    });
  }

  Future<List<Map<String, dynamic>>> getFertilizerApplications(
    String blockId,
  ) async {
    final db = await database;
    return db.query(
      'fertilizer_applications',
      where: 'block_id = ?',
      whereArgs: [blockId],
      orderBy: 'applied_date DESC, rowid DESC',
    );
  }

  Future<void> insertManualCashEntry({
    required String blockId,
    required String entryType,
    required String category,
    required int amountIdr,
    required DateTime entryDate,
    String? notes,
  }) async {
    final db = await database;
    await db.insert('cashbook_entries', {
      'id': _uuid.v4(),
      'block_id': blockId,
      'entry_type': entryType,
      'category': category,
      'amount_idr': amountIdr,
      'entry_date': entryDate.toIso8601String().split('T').first,
      'notes': notes,
    });
  }

  Future<List<Map<String, dynamic>>> getCashbook(String blockId) async {
    final db = await database;
    return db.query(
      'cashbook_entries',
      where: 'block_id = ?',
      whereArgs: [blockId],
      orderBy: 'entry_date DESC, rowid DESC',
    );
  }

  Future<void> insertDiagnosis({
    required String blockId,
    required String symptomTitle,
    required String suspectedCause,
    required int confidenceScore,
    required String statusLabel,
    required DateTime recheckDate,
  }) async {
    final db = await database;
    await db.insert('diagnosis_records', {
      'id': _uuid.v4(),
      'block_id': blockId,
      'symptom_title': symptomTitle,
      'suspected_cause': suspectedCause,
      'confidence_score': confidenceScore,
      'status_label': statusLabel,
      'recheck_date': recheckDate.toIso8601String().split('T').first,
      'created_at': DateTime.now().toIso8601String().split('T').first,
    });
  }

  Future<List<Map<String, dynamic>>> getDiagnoses(String blockId) async {
    final db = await database;
    return db.query(
      'diagnosis_records',
      where: 'block_id = ?',
      whereArgs: [blockId],
      orderBy: 'rowid DESC',
    );
  }
}
