import 'package:bim493_hw4/providers/product_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_product_dao.dart';

void main() {
  late FakeProductDao dao;
  late ProductProvider provider;

  setUp(() async {
    dao = FakeProductDao([
      testProduct('111', name: 'Milk'),
      testProduct('222', name: 'Bread'),
    ]);
    provider = ProductProvider(dao);
    await provider.load();
  });

  test('search shows only the match', () async {
    expect(await provider.search('111'), isTrue);

    expect(provider.products.single.barcodeNo, '111');
    expect(provider.searchedBarcode, '111');
  });

  test('search for unknown barcode leaves the grid unchanged', () async {
    expect(await provider.search('999'), isFalse);

    expect(provider.products, hasLength(2));
    expect(provider.searchedBarcode, isNull);
  });

  test('clearSearch shows all products', () async {
    await provider.search('111');
    await provider.clearSearch();

    expect(provider.products, hasLength(2));
    expect(provider.searchedBarcode, isNull);
  });

  test('add rejects duplicate barcode', () async {
    expect(await provider.add(testProduct('111', name: 'Other')), isFalse);

    expect((await dao.findByBarcode('111'))?.productName, 'Milk');
  });

  test('add clears search and refreshes', () async {
    await provider.search('111');

    expect(await provider.add(testProduct('333')), isTrue);

    expect(provider.products, hasLength(3));
    expect(provider.searchedBarcode, isNull);
  });

  test('update keeps search filter', () async {
    await provider.search('111');

    await provider.update(testProduct('111', name: 'Fresh Milk'));

    expect(provider.products.single.productName, 'Fresh Milk');
  });

  test('deleting searched product shows all', () async {
    await provider.search('111');

    await provider.delete('111');

    expect(provider.searchedBarcode, isNull);
    expect(provider.products.single.barcodeNo, '222');
  });

  test('every CRUD call notifies listeners', () async {
    var calls = 0;
    provider.addListener(() => calls++);

    await provider.load();
    expect(calls, 1);
    await provider.add(testProduct('333'));
    expect(calls, 2);
    await provider.update(testProduct('333', name: 'Tea'));
    expect(calls, 3);
    await provider.delete('333');
    expect(calls, 4);
  });
}
