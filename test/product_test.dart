import 'package:bim493_hw4/models/product.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('calculatePrice adds tax', () {
    expect(Product.calculatePrice(100, 20), 120.0);
    expect(Product.calculatePrice(9.99, 18), 11.79);
    expect(Product.calculatePrice(50, 0), 50.0);
  });

  test('map round trip keeps null stock', () {
    const product = Product(
      barcodeNo: '00123',
      productName: 'Milk',
      category: 'Dairy',
      unitPrice: 12.5,
      taxRate: 20,
      price: 15,
    );

    final copy = Product.fromMap(product.toMap());

    expect(copy.barcodeNo, '00123');
    expect(copy.productName, 'Milk');
    expect(copy.category, 'Dairy');
    expect(copy.unitPrice, 12.5);
    expect(copy.taxRate, 20);
    expect(copy.price, 15);
    expect(copy.stockInfo, isNull);
  });
}
