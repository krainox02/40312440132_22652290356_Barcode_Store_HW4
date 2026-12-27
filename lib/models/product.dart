/// A single row of the ProductTable.
class Product {
  const Product({
    required this.barcodeNo,
    required this.productName,
    required this.category,
    required this.unitPrice,
    required this.taxRate,
    required this.price,
    this.stockInfo,
  });

  /// Primary key. Kept as a string so that leading zeros are not lost.
  final String barcodeNo;
  final String productName;
  final String category;

  /// Price without tax.
  final double unitPrice;

  /// Tax percentage, e.g. 20 means 20%.
  final int taxRate;

  /// Sale price, tax included.
  final double price;

  /// Null means that the stock information was not given.
  final int? stockInfo;

  /// Adds the tax to [unitPrice] and rounds the result to 2 decimals.
  static double calculatePrice(double unitPrice, int taxRate) {
    return (unitPrice * (100 + taxRate)).round() / 100;
  }

  /// The keys are the column names of the ProductTable.
  Map<String, Object?> toMap() {
    return {
      'BarcodeNo': barcodeNo,
      'ProductName': productName,
      'Category': category,
      'UnitPrice': unitPrice,
      'TaxRate': taxRate,
      'Price': price,
      'StockInfo': stockInfo,
    };
  }

  factory Product.fromMap(Map<String, Object?> map) {
    return Product(
      barcodeNo: map['BarcodeNo'] as String,
      productName: map['ProductName'] as String,
      category: map['Category'] as String,
      unitPrice: (map['UnitPrice'] as num).toDouble(),
      taxRate: map['TaxRate'] as int,
      price: (map['Price'] as num).toDouble(),
      stockInfo: map['StockInfo'] as int?,
    );
  }
}
