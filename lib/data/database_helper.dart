import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Opens the local SQLite database and creates the ProductTable on first run.
class DatabaseHelper {
  /// [databasePath] is only given by the tests. The app uses the default path.
  DatabaseHelper({this.databasePath});

  static const String tableName = 'ProductTable';
  static const String _fileName = 'barcode_store.db';

  final String? databasePath;
  Database? _database;

  Future<Database> get database async => _database ??= await _open();

  Future<Database> _open() async {
    final path = databasePath ?? join(await getDatabasesPath(), _fileName);
    return openDatabase(path, version: 1, onCreate: _createTable);
  }

  Future<void> _createTable(Database db, int version) async {
    // StockInfo is the only column that can be NULL.
    // The CHECK rule still accepts NULL, it only rejects negative numbers.
    await db.execute('''
      CREATE TABLE $tableName (
        BarcodeNo   TEXT    NOT NULL PRIMARY KEY,
        ProductName TEXT    NOT NULL,
        Category    TEXT    NOT NULL,
        UnitPrice   REAL    NOT NULL,
        TaxRate     INTEGER NOT NULL,
        Price       REAL    NOT NULL,
        StockInfo   INTEGER CHECK (StockInfo >= 0)
      )
    ''');
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
