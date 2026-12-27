import 'package:sqflite/sqflite.dart';

import '../models/product.dart';
import 'database_helper.dart';

/// Thrown when a product is added with a barcode that is already in use.
class DuplicateBarcodeException implements Exception {
  const DuplicateBarcodeException(this.barcodeNo);

  final String barcodeNo;

  @override
  String toString() => 'A product with barcode $barcodeNo already exists.';
}

/// Data access layer: every SQL query about products is in this class.
class ProductDao {
  ProductDao(this._databaseHelper);

  final DatabaseHelper _databaseHelper;

  static const String _table = DatabaseHelper.tableName;

  Future<List<Product>> getAll() async {
    final db = await _databaseHelper.database;
    final rows = await db.query(_table, orderBy: 'ProductName COLLATE NOCASE');
    return rows.map(Product.fromMap).toList();
  }

  /// Returns null when there is no product with this barcode.
  Future<Product?> findByBarcode(String barcodeNo) async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      _table,
      where: 'BarcodeNo = ?',
      whereArgs: [barcodeNo],
      limit: 1,
    );
    return rows.isEmpty ? null : Product.fromMap(rows.first);
  }

  /// Throws [DuplicateBarcodeException] if the barcode is already in the table.
  Future<void> insert(Product product) async {
    final db = await _databaseHelper.database;
    try {
      await db.insert(_table, product.toMap());
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw DuplicateBarcodeException(product.barcodeNo);
      }
      rethrow;
    }
  }

  Future<void> update(Product product) async {
    final db = await _databaseHelper.database;
    await db.update(
      _table,
      product.toMap(),
      where: 'BarcodeNo = ?',
      whereArgs: [product.barcodeNo],
    );
  }

  Future<void> delete(String barcodeNo) async {
    final db = await _databaseHelper.database;
    await db.delete(_table, where: 'BarcodeNo = ?', whereArgs: [barcodeNo]);
  }
}
