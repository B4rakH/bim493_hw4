import 'dart:io';

import 'package:bim493_hw4/data/product_dao.dart';
import 'package:bim493_hw4/models/product.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Product product(String barcodeNo, {String name = 'Milk', int? stock = 5}) {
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

void main() {
  late ProductDao dao;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    dao = await ProductDao.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });

  tearDown(() => dao.close());

  test('insert then find keeps leading zeros', () async {
    await dao.insert(product('00123'));

    expect((await dao.findByBarcode('00123'))?.barcodeNo, '00123');
    expect(await dao.findByBarcode('123'), isNull);
  });

  test('getAll orders products by name', () async {
    await dao.insert(product('1', name: 'Tea'));
    await dao.insert(product('2', name: 'Bread'));

    final names = (await dao.getAll()).map((p) => p.productName);
    expect(names, ['Bread', 'Tea']);
  });

  test('getAll ignores upper and lower case when ordering', () async {
    await dao.insert(product('1', name: 'Zebra'));
    await dao.insert(product('2', name: 'apple'));

    final names = (await dao.getAll()).map((p) => p.productName);
    expect(names, ['apple', 'Zebra']);
  });

  test('duplicate barcode throws and keeps the original', () async {
    await dao.insert(product('111'));

    await expectLater(
      dao.insert(product('111', name: 'Other')),
      throwsA(isA<DatabaseException>()),
    );
    expect((await dao.findByBarcode('111'))?.productName, 'Milk');
  });

  test('update changes values and can remove stock', () async {
    await dao.insert(product('111'));

    await dao.update(product('111', name: 'Fresh Milk', stock: null));

    final updated = await dao.findByBarcode('111');
    expect(updated?.productName, 'Fresh Milk');
    expect(updated?.stockInfo, isNull);
  });

  test('delete removes only that product', () async {
    await dao.insert(product('111'));
    await dao.insert(product('222'));

    await dao.delete('111');

    expect((await dao.getAll()).single.barcodeNo, '222');
  });

  test('data persists after reopen', () async {
    final folder = await Directory.systemTemp.createTemp('product_dao_test');
    addTearDown(() => folder.delete(recursive: true));
    final path = join(folder.path, 'products.db');

    final first = await ProductDao.open(
      factory: databaseFactoryFfi,
      path: path,
    );
    await first.insert(product('111'));
    await first.close();

    final second = await ProductDao.open(
      factory: databaseFactoryFfi,
      path: path,
    );
    final products = await second.getAll();
    await second.close();

    expect(products, hasLength(1));
  });
}
