import 'package:flutter/foundation.dart';

import '../data/product_dao.dart';
import '../models/product.dart';

/// Holds the products shown in the grid and refreshes them after each change.
class ProductProvider extends ChangeNotifier {
  ProductProvider(this._dao);

  final ProductDao _dao;

  List<Product> _products = [];
  String? _searchedBarcode;

  List<Product> get products => _products;

  /// The barcode being shown, or null when all products are shown.
  String? get searchedBarcode => _searchedBarcode;

  Future<void> load() async {
    final barcode = _searchedBarcode;
    if (barcode == null) {
      _products = await _dao.getAll();
    } else {
      final product = await _dao.findByBarcode(barcode);
      _products = [?product];
    }
    notifyListeners();
  }

  /// Shows only the matching product. Returns false if there is no match.
  Future<bool> search(String barcodeNo) async {
    final product = await _dao.findByBarcode(barcodeNo);
    if (product == null) return false;

    _searchedBarcode = barcodeNo;
    await load();
    return true;
  }

  Future<void> clearSearch() async {
    _searchedBarcode = null;
    await load();
  }

  /// Returns false if a product with the same barcode already exists.
  Future<bool> add(Product product) async {
    final existing = await _dao.findByBarcode(product.barcodeNo);
    if (existing != null) return false;

    await _dao.insert(product);
    await clearSearch();
    return true;
  }

  Future<void> update(Product product) async {
    await _dao.update(product);
    await load();
  }

  Future<void> delete(String barcodeNo) async {
    await _dao.delete(barcodeNo);
    if (_searchedBarcode == barcodeNo) _searchedBarcode = null;
    await load();
  }
}
