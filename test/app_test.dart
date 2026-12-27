import 'package:barcode_store/data/database_helper.dart';
import 'package:barcode_store/data/product_dao.dart';
import 'package:barcode_store/main.dart';
import 'package:barcode_store/models/product.dart';
import 'package:barcode_store/widgets/product_cards.dart';
import 'package:barcode_store/widgets/product_table.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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
  barcodeNo: '8690000000029',
  productName: 'Blue Pen',
  category: 'Stationery',
  unitPrice: 15,
  taxRate: 20,
  price: 18,
);

/// These tests use the whole app the way a user does: they type into the
/// fields, press the buttons and check what is shown and what is stored.
void main() {
  late DatabaseHelper helper;
  late ProductDao dao;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() {
    helper = DatabaseHelper(databasePath: inMemoryDatabasePath);
    dao = ProductDao(helper);
  });

  tearDown(() => helper.close());

  Future<void> openApp(
    WidgetTester tester, {
    List<Product> products = const [],
    Size size = const Size(400, 800),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    for (final product in products) {
      await dao.insert(product);
    }
    await tester.pumpWidget(BarcodeStoreApp(productDao: dao));
    await tester.pumpAndSettle();
  }

  Finder field(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(TextField));

  Future<void> search(WidgetTester tester, String barcode) async {
    await tester.enterText(field('Barcode No'), barcode);
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
  }

  Future<void> fillForm(
    WidgetTester tester, {
    String? barcode,
    String name = 'Olive Oil',
    String category = 'Food',
    String unitPrice = '200',
    String taxRate = '10',
    String stock = '',
  }) async {
    if (barcode != null) {
      await tester.enterText(field('Barcode No *'), barcode);
    }
    await tester.enterText(field('Product Name *'), name);
    await tester.enterText(field('Category *'), category);
    await tester.enterText(field('Unit Price *'), unitPrice);
    await tester.enterText(field('Tax Rate *'), taxRate);
    await tester.enterText(field('Stock (optional)'), stock);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
  }

  group('Search', () {
    testWidgets('shows only the found product, then all again', (tester) async {
      await openApp(tester, products: [milk, pen]);
      expect(find.text('2 products'), findsOneWidget);

      await search(tester, milk.barcodeNo);
      expect(find.text('Milk 1 L'), findsOneWidget);
      expect(find.text('Blue Pen'), findsNothing);

      await tester.tap(find.text('Show all'));
      await tester.pumpAndSettle();
      expect(find.text('Milk 1 L'), findsOneWidget);
      expect(find.text('Blue Pen'), findsOneWidget);
    });

    testWidgets('empty barcode shows an error', (tester) async {
      await openApp(tester, products: [milk]);
      await search(tester, '');
      expect(find.text('Please enter a barcode number'), findsOneWidget);
    });

    testWidgets('unknown barcode offers to add the product', (tester) async {
      await openApp(tester, products: [milk]);
      await search(tester, '555');
      expect(
        find.text('Product not found. Would you like to add a new product?'),
        findsOneWidget,
      );

      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      await fillForm(tester); // The barcode is already filled in.
      await save(tester);

      expect(find.text('Olive Oil was added.'), findsOneWidget);
      expect((await dao.findByBarcode('555'))?.price, 220);
      expect(find.text('2 products'), findsOneWidget);
    });

    testWidgets('answering No stays on the main screen', (tester) async {
      await openApp(tester, products: [milk]);
      await search(tester, '555');
      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();
      expect(find.text('Milk 1 L'), findsOneWidget);
      expect(find.text('Save'), findsNothing);
    });
  });

  group('Add', () {
    Future<void> openForm(WidgetTester tester) async {
      await tester.tap(find.text('Add Product'));
      await tester.pumpAndSettle();
    }

    testWidgets('new product appears in the grid without stock', (
      tester,
    ) async {
      await openApp(tester);
      expect(find.textContaining('No products yet'), findsOneWidget);

      await openForm(tester);
      await fillForm(tester, barcode: '777', unitPrice: '24,90');
      expect(find.text('₺27.39'), findsOneWidget); // Calculated price
      await save(tester);

      expect(find.text('Olive Oil'), findsOneWidget);
      expect(find.text('Not specified'), findsOneWidget);
      final saved = await dao.findByBarcode('777');
      expect(saved?.unitPrice, 24.9);
      expect(saved?.stockInfo, isNull);
    });

    testWidgets('empty fields are rejected', (tester) async {
      await openApp(tester);
      await openForm(tester);
      await save(tester);

      expect(find.text('Please enter a barcode number'), findsOneWidget);
      expect(find.text('Product name is required'), findsOneWidget);
      expect(find.text('Category is required'), findsOneWidget);
      expect(find.text('Unit price is required'), findsOneWidget);
      expect(find.text('Tax rate is required'), findsOneWidget);
      expect(await dao.getAll(), isEmpty);
    });

    testWidgets('duplicate barcode is rejected', (tester) async {
      await openApp(tester, products: [milk]);
      await openForm(tester);
      await fillForm(tester, barcode: milk.barcodeNo);
      await save(tester);

      expect(find.text('This barcode is already in use'), findsOneWidget);
      expect((await dao.getAll()).single.productName, 'Milk 1 L');

      // The form can be saved after the barcode is corrected.
      await fillForm(tester, barcode: '888');
      await save(tester);
      expect(await dao.getAll(), hasLength(2));
    });

    testWidgets('negative numbers are rejected', (tester) async {
      await openApp(tester);
      await openForm(tester);
      await fillForm(
        tester,
        barcode: '777',
        unitPrice: '-5',
        taxRate: '-1',
        stock: '-3',
      );
      await save(tester);

      expect(find.text('Unit price must be greater than 0'), findsOneWidget);
      expect(find.text('Tax rate must be between 0 and 100'), findsOneWidget);
      expect(find.text('Stock cannot be negative'), findsOneWidget);
      expect(await dao.getAll(), isEmpty);
    });

    testWidgets('Cancel does not save anything', (tester) async {
      await openApp(tester);
      await openForm(tester);
      await fillForm(tester, barcode: '777');
      await tester.ensureVisible(find.text('Cancel'));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await dao.getAll(), isEmpty);
      expect(find.textContaining('No products yet'), findsOneWidget);
    });
  });

  testWidgets('Edit fills the form and updates the product', (tester) async {
    await openApp(tester, products: [milk]);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Product'), findsOneWidget);
    expect(find.text(milk.barcodeNo), findsOneWidget);
    expect(find.text('Milk 1 L'), findsOneWidget);
    expect(find.text('40.00'), findsOneWidget);

    await fillForm(
      tester,
      name: 'Oat Milk',
      category: 'Beverages',
      unitPrice: '50',
      stock: '0',
    );
    await save(tester);

    expect(find.text('Oat Milk was updated.'), findsOneWidget);
    expect(find.text('Oat Milk'), findsOneWidget);
    expect(find.text('₺55.00'), findsOneWidget);
    expect(find.text('Out of stock'), findsOneWidget);
    expect((await dao.getAll()).single.price, 55);
  });

  testWidgets('Delete asks for confirmation first', (tester) async {
    await openApp(tester, products: [milk]);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete product?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await dao.getAll(), hasLength(1));

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Milk 1 L was deleted.'), findsOneWidget);
    expect(await dao.getAll(), isEmpty);
  });

  group('Responsive layout', () {
    // An overflow on any of these sizes makes the test fail by itself.
    const sizes = {
      'small phone': Size(320, 568),
      'phone': Size(412, 915),
      'phone in landscape': Size(800, 360),
      'tablet': Size(768, 1024),
      'tablet in landscape': Size(1280, 800),
    };
    const longName = Product(
      barcodeNo: '12345678901234567890',
      productName:
          'Extra Virgin Cold Pressed Olive Oil in Dark Glass Bottle, 5 L',
      category: 'Oils, Vinegars & Dressings',
      unitPrice: 123456789.99,
      taxRate: 100,
      price: 246913579.98,
      stockInfo: 999999999,
    );

    for (final MapEntry(key: name, value: size) in sizes.entries) {
      testWidgets('$name shows the grid and the form', (tester) async {
        await openApp(tester, products: [milk, pen, longName], size: size);
        final isWide = size.width >= 840;
        expect(
          find.byType(ProductTable),
          isWide ? findsOneWidget : findsNothing,
        );
        expect(
          find.byType(ProductCards),
          isWide ? findsNothing : findsOneWidget,
        );

        await tester.tap(find.text('Add Product'));
        await tester.pumpAndSettle();
        await save(tester);
        expect(find.text('Product name is required'), findsOneWidget);
      });
    }
  });
}
