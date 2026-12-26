import 'package:bim493_hw4/data/product_dao.dart';
import 'package:bim493_hw4/models/product.dart';

/// Keeps products in memory so tests do not need a real database.
class FakeProductDao implements ProductDao {
  FakeProductDao([List<Product> initial = const []]) {
    for (final product in initial) {
      _products[product.barcodeNo] = product;
    }
  }

  final _products = <String, Product>{};
  int insertCount = 0;

  @override
  Future<List<Product>> getAll() async => _products.values.toList();

  @override
  Future<Product?> findByBarcode(String barcodeNo) async =>
      _products[barcodeNo];

  @override
  Future<void> insert(Product product) async {
    insertCount++;
    _products[product.barcodeNo] = product;
  }

  @override
  Future<void> update(Product product) async {
    _products[product.barcodeNo] = product;
  }

  @override
  Future<void> delete(String barcodeNo) async {
    _products.remove(barcodeNo);
  }

  @override
  Future<void> close() async {}
}

/// Creates a product with sensible defaults for tests.
Product testProduct(String barcodeNo, {String name = 'Milk', int? stock = 5}) {
  return Product(
    barcodeNo: barcodeNo,
    productName: name,
    category: 'Dairy',
    unitPrice: 12.5,
    taxRate: 20,
    price: 15,
    stockInfo: stock,
  );
}
