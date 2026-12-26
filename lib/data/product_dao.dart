import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/product.dart';

/// Reads and writes products in the local SQLite database.
class ProductDao {
  ProductDao._(this._db);

  static const _table = 'ProductTable';

  final Database _db;

  /// Opens the database and creates the table on first launch.
  /// [factory] and [path] are only passed by tests.
  static Future<ProductDao> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final dbFactory = factory ?? databaseFactory;
    final dbPath =
        path ?? join(await dbFactory.getDatabasesPath(), 'products.db');

    final db = await dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) => db.execute('''
          CREATE TABLE $_table (
            BarcodeNo TEXT PRIMARY KEY NOT NULL,
            ProductName TEXT NOT NULL,
            Category TEXT NOT NULL,
            UnitPrice REAL NOT NULL,
            TaxRate INTEGER NOT NULL,
            Price REAL NOT NULL,
            StockInfo INTEGER
          )
        '''),
      ),
    );
    return ProductDao._(db);
  }

  Future<List<Product>> getAll() async {
    final rows = await _db.query(_table, orderBy: 'ProductName COLLATE NOCASE');
    return rows.map(Product.fromMap).toList();
  }

  Future<Product?> findByBarcode(String barcodeNo) async {
    final rows = await _db.query(
      _table,
      where: 'BarcodeNo = ?',
      whereArgs: [barcodeNo],
    );
    return rows.isEmpty ? null : Product.fromMap(rows.first);
  }

  Future<void> insert(Product product) async {
    await _db.insert(_table, product.toMap());
  }

  Future<void> update(Product product) async {
    await _db.update(
      _table,
      product.toMap(),
      where: 'BarcodeNo = ?',
      whereArgs: [product.barcodeNo],
    );
  }

  Future<void> delete(String barcodeNo) async {
    await _db.delete(_table, where: 'BarcodeNo = ?', whereArgs: [barcodeNo]);
  }

  Future<void> close() => _db.close();
}
