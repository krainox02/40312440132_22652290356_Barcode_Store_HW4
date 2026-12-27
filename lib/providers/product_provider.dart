import 'package:flutter/foundation.dart';

import '../data/product_dao.dart';
import '../models/product.dart';

/// Holds the products shown on the main screen.
///
/// Every CRUD method writes to the database first, then reads the list again
/// and calls [notifyListeners], so the UI always shows what is really stored.
class ProductProvider extends ChangeNotifier {
  ProductProvider(this._dao);

  final ProductDao _dao;

  List<Product> _products = [];
  String? _searchedBarcode;
  bool _isLoading = true;
  bool _hasError = false;

  /// All products, or only the found product while a search is active.
  List<Product> get products => _products;

  /// The barcode of the active search. Null when all products are shown.
  String? get searchedBarcode => _searchedBarcode;

  bool get isLoading => _isLoading;

  /// True when the products could not be read from the database.
  bool get hasError => _hasError;

  Future<void> loadProducts() async {
    try {
      await _refresh();
      _hasError = false;
    } catch (e) {
      debugPrint('Products could not be loaded: $e');
      _hasError = true;
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Queries the database for [barcodeNo] and returns true if it exists.
  /// When it exists, only that product stays in [products].
  Future<bool> search(String barcodeNo) async {
    final product = await _dao.findByBarcode(barcodeNo);
    _searchedBarcode = product?.barcodeNo;
    await _refresh();
    notifyListeners();
    return product != null;
  }

  /// Ends the search and shows all products again.
  Future<void> clearSearch() async {
    _searchedBarcode = null;
    await loadProducts();
  }

  /// Throws [DuplicateBarcodeException] if the barcode is already in use.
  Future<void> addProduct(Product product) async {
    await _dao.insert(product);
    await clearSearch();
  }

  Future<void> updateProduct(Product product) async {
    await _dao.update(product);
    await loadProducts();
  }

  Future<void> deleteProduct(String barcodeNo) async {
    await _dao.delete(barcodeNo);
    if (_searchedBarcode == barcodeNo) _searchedBarcode = null;
    await loadProducts();
  }

  Future<void> _refresh() async {
    final barcode = _searchedBarcode;
    if (barcode == null) {
      _products = await _dao.getAll();
    } else {
      final product = await _dao.findByBarcode(barcode);
      _products = [?product];
    }
  }
}
