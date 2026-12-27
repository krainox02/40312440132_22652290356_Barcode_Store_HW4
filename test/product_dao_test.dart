import 'dart:io';

import 'package:barcode_store/data/database_helper.dart';
import 'package:barcode_store/data/product_dao.dart';
import 'package:barcode_store/models/product.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const milk = Product(
  barcodeNo: '8690000000012',
  productName: 'Milk 1 L',
  category: 'Dairy',
  unitPrice: 40,
  taxRate: 1,
  price: 40.4,
  stockInfo: 25,
);

const pen = Product(
  barcodeNo: '0012345',
  productName: 'Blue Pen',
  category: 'Stationery',
  unitPrice: 15,
  taxRate: 20,
  price: 18,
);

/// These tests run the real SQL queries on a real SQLite file.
void main() {
  late Directory folder;
  late String databasePath;
  late DatabaseHelper helper;
  late ProductDao dao;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    folder = Directory.systemTemp.createTempSync('barcode_store_test');
    databasePath = join(folder.path, 'test.db');
    helper = DatabaseHelper(databasePath: databasePath);
    dao = ProductDao(helper);
  });

  tearDown(() async {
    await helper.close();
    folder.deleteSync(recursive: true);
  });

  test('ProductTable has the columns from the assignment', () async {
    final db = await helper.database;
    final info = await db.rawQuery('PRAGMA table_info(ProductTable)');
    final columns = {
      for (final column in info)
        column['name']: (column['type'], column['notnull'], column['pk']),
    };
    expect(columns, {
      'BarcodeNo': ('TEXT', 1, 1),
      'ProductName': ('TEXT', 1, 0),
      'Category': ('TEXT', 1, 0),
      'UnitPrice': ('REAL', 1, 0),
      'TaxRate': ('INTEGER', 1, 0),
      'Price': ('REAL', 1, 0),
      'StockInfo': ('INTEGER', 0, 0),
    });
  });

  test('inserted product can be found by its barcode', () async {
    await dao.insert(milk);
    final found = await dao.findByBarcode(milk.barcodeNo);
    expect(found?.toMap(), milk.toMap());
    expect(await dao.findByBarcode('999'), isNull);
  });

  test('stock can be null and leading zeros of the barcode are kept', () async {
    await dao.insert(pen);
    final found = await dao.findByBarcode('0012345');
    expect(found?.barcodeNo, '0012345');
    expect(found?.stockInfo, isNull);
    expect(await dao.findByBarcode('12345'), isNull);
  });

  test('duplicate barcode is rejected and the first product is kept', () async {
    await dao.insert(milk);
    final duplicate = Product.fromMap({
      ...milk.toMap(),
      'ProductName': 'Another product',
    });
    await expectLater(
      dao.insert(duplicate),
      throwsA(isA<DuplicateBarcodeException>()),
    );
    final products = await dao.getAll();
    expect(products.single.productName, 'Milk 1 L');
  });

  test('database rejects negative stock', () async {
    final invalid = Product.fromMap({...milk.toMap(), 'StockInfo': -1});
    await expectLater(dao.insert(invalid), throwsA(isA<DatabaseException>()));
    expect(await dao.getAll(), isEmpty);
  });

  test('update changes only the given product', () async {
    await dao.insert(milk);
    await dao.insert(pen);
    await dao.update(
      Product.fromMap({...milk.toMap(), 'ProductName': 'Oat Milk'}),
    );
    final names = (await dao.getAll()).map((p) => p.productName);
    expect(names, ['Blue Pen', 'Oat Milk']);
  });

  test('delete removes only the given product', () async {
    await dao.insert(milk);
    await dao.insert(pen);
    await dao.delete(milk.barcodeNo);
    expect((await dao.getAll()).single.barcodeNo, pen.barcodeNo);
  });

  test(
    'data is still there after the database is closed and reopened',
    () async {
      await dao.insert(milk);
      await helper.close();

      final reopened = DatabaseHelper(databasePath: databasePath);
      final products = await ProductDao(reopened).getAll();
      await reopened.close();
      expect(products.single.toMap(), milk.toMap());
    },
  );
}
