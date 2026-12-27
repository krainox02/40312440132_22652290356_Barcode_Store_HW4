import 'package:barcode_store/models/product.dart';
import 'package:barcode_store/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('barcode must not be empty and must contain digits only', () {
    expect(Validators.barcode(null), isNotNull);
    expect(Validators.barcode('   '), isNotNull);
    expect(Validators.barcode('86900A'), isNotNull);
    expect(Validators.barcode('8690000000012'), isNull);
  });

  test('required fields reject empty text and spaces', () {
    expect(Validators.required('', 'Category'), 'Category is required');
    expect(Validators.required('  ', 'Category'), 'Category is required');
    expect(Validators.required('Dairy', 'Category'), isNull);
  });

  test('unit price must be a number greater than 0', () {
    expect(Validators.unitPrice(''), isNotNull);
    expect(Validators.unitPrice('-'), isNotNull);
    expect(Validators.unitPrice('0'), isNotNull);
    expect(Validators.unitPrice('-5'), isNotNull);
    expect(Validators.unitPrice('12.50'), isNull);
    expect(Validators.unitPrice('12,50'), isNull);
  });

  test('tax rate must be a whole number between 0 and 100', () {
    expect(Validators.taxRate(''), isNotNull);
    expect(Validators.taxRate('-1'), isNotNull);
    expect(Validators.taxRate('101'), isNotNull);
    expect(Validators.taxRate('0'), isNull);
    expect(Validators.taxRate('100'), isNull);
  });

  test('stock is optional but cannot be negative', () {
    expect(Validators.stock(''), isNull);
    expect(Validators.stock('0'), isNull);
    expect(Validators.stock('25'), isNull);
    expect(Validators.stock('-1'), 'Stock cannot be negative');
    expect(Validators.stock('2.5'), isNotNull);
  });

  test('price is the unit price plus tax, rounded to 2 decimals', () {
    expect(Product.calculatePrice(100, 20), 120);
    expect(Product.calculatePrice(24.90, 10), 27.39);
    expect(Product.calculatePrice(9.99, 1), 10.09);
    expect(Product.calculatePrice(15.5, 0), 15.5);
  });
}
