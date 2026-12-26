import 'package:bim493_hw4/models/product.dart';
import 'package:bim493_hw4/providers/product_provider.dart';
import 'package:bim493_hw4/screens/product_form_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'fake_product_dao.dart';

void main() {
  late FakeProductDao dao;

  setUp(() => dao = FakeProductDao());

  /// Opens the form from a start page, so that closing it can be checked.
  Future<void> openForm(
    WidgetTester tester, {
    Product? product,
    String? initialBarcode,
  }) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ProductProvider(dao),
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<bool>(
                  builder: (_) => ProductFormScreen(
                    product: product,
                    initialBarcode: initialBarcode,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String key, String text) =>
      tester.enterText(find.byKey(Key(key)), text);

  Future<void> fillValidForm(WidgetTester tester) async {
    await enter(tester, 'barcode', '111');
    await enter(tester, 'name', 'Milk');
    await enter(tester, 'category', 'Dairy');
    await enter(tester, 'unitPrice', '12,50');
    await enter(tester, 'taxRate', '20');
    await enter(tester, 'stock', '5');
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
  }

  String textOf(WidgetTester tester, String key) => tester
      .widget<EditableText>(
        find.descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(EditableText),
        ),
      )
      .controller
      .text;

  testWidgets('empty form shows required errors', (tester) async {
    await openForm(tester);
    await save(tester);

    expect(find.text('This field is required'), findsNWidgets(5));
    expect(dao.insertCount, 0);
  });

  testWidgets('error disappears after correcting the field', (tester) async {
    await openForm(tester);
    await save(tester);
    await enter(tester, 'name', 'Milk');
    await tester.pumpAndSettle();

    expect(find.text('This field is required'), findsNWidgets(4));
  });

  testWidgets('form starts at the top of a tall screen', (tester) async {
    await openForm(tester);

    expect(tester.getTopLeft(find.byKey(const Key('barcode'))).dy, 56 + 16);
  });

  testWidgets('spaces only counts as empty', (tester) async {
    await openForm(tester);
    await fillValidForm(tester);
    await enter(tester, 'name', '   ');
    await save(tester);

    expect(find.text('This field is required'), findsOneWidget);
    expect(dao.insertCount, 0);
  });

  testWidgets('negative stock is rejected', (tester) async {
    await openForm(tester);
    await fillValidForm(tester);
    await enter(tester, 'stock', '-1');
    await save(tester);

    expect(find.text('Stock must be 0 or more'), findsOneWidget);
    expect(dao.insertCount, 0);
  });

  testWidgets('empty stock is saved as null', (tester) async {
    await openForm(tester);
    await fillValidForm(tester);
    await enter(tester, 'stock', '');
    await save(tester);

    final saved = await dao.findByBarcode('111');
    expect(saved, isNotNull);
    expect(saved!.stockInfo, isNull);
  });

  testWidgets('invalid price and tax are rejected', (tester) async {
    await openForm(tester);
    await fillValidForm(tester);
    await enter(tester, 'taxRate', '101');

    for (final price in ['0', '-5', 'abc', 'Infinity']) {
      await enter(tester, 'unitPrice', price);
      await save(tester);

      expect(find.text('Enter a price greater than 0'), findsOneWidget);
      expect(
        find.text('Enter a whole number between 0 and 100'),
        findsOneWidget,
      );
    }
    expect(dao.insertCount, 0);
  });

  testWidgets('price is calculated and accepts comma', (tester) async {
    await openForm(tester);
    await fillValidForm(tester);
    await tester.pump();

    expect(textOf(tester, 'price'), '15.00');

    await save(tester);
    final saved = await dao.findByBarcode('111');
    expect(saved?.unitPrice, 12.5);
    expect(saved?.price, 15);
    expect(find.byType(ProductFormScreen), findsNothing);
  });

  testWidgets('duplicate barcode shows message', (tester) async {
    dao = FakeProductDao([testProduct('111', name: 'Original')]);
    await openForm(tester);
    await fillValidForm(tester);
    await save(tester);

    expect(
      find.text('A product with this barcode already exists'),
      findsOneWidget,
    );
    expect(find.byType(ProductFormScreen), findsOneWidget);
    expect((await dao.findByBarcode('111'))?.productName, 'Original');
  });

  testWidgets('database error shows message and keeps the form', (
    tester,
  ) async {
    dao = _FailingDao();
    await openForm(tester);
    await fillValidForm(tester);
    await save(tester);

    expect(
      find.text('Could not save the product. Please try again.'),
      findsOneWidget,
    );
    expect(find.byType(ProductFormScreen), findsOneWidget);
  });

  testWidgets('double tap on Save inserts once', (tester) async {
    dao = _SlowDao();
    await openForm(tester);
    await fillValidForm(tester);
    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(dao.insertCount, 1);
    expect(find.byType(ProductFormScreen), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('Cancel while saving closes only the form', (tester) async {
    dao = _SlowDao();
    await openForm(tester);
    await fillValidForm(tester);
    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(ProductFormScreen), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('edit mode is prefilled and updates', (tester) async {
    final product = testProduct('111');
    dao = FakeProductDao([product]);
    await openForm(tester, product: product);

    expect(find.text('Edit Product'), findsOneWidget);
    expect(textOf(tester, 'barcode'), '111');
    expect(textOf(tester, 'name'), 'Milk');
    expect(textOf(tester, 'category'), 'Dairy');
    expect(textOf(tester, 'unitPrice'), '12.5');
    expect(textOf(tester, 'taxRate'), '20');
    expect(textOf(tester, 'price'), '15.00');
    expect(textOf(tester, 'stock'), '5');
    final barcode = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('barcode')),
        matching: find.byType(EditableText),
      ),
    );
    expect(barcode.readOnly, isTrue);

    await enter(tester, 'name', 'Fresh Milk');
    await save(tester);

    expect((await dao.findByBarcode('111'))?.productName, 'Fresh Milk');
    expect(dao.insertCount, 0);
  });

  testWidgets('Cancel saves nothing', (tester) async {
    await openForm(tester);
    await fillValidForm(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(dao.insertCount, 0);
    expect(find.byType(ProductFormScreen), findsNothing);
  });

  testWidgets('initialBarcode is prefilled', (tester) async {
    await openForm(tester, initialBarcode: '00123');

    expect(find.text('Add Product'), findsOneWidget);
    expect(textOf(tester, 'barcode'), '00123');
  });
}

class _FailingDao extends FakeProductDao {
  @override
  Future<void> insert(Product product) => throw Exception('disk full');
}

class _SlowDao extends FakeProductDao {
  @override
  Future<void> insert(Product product) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await super.insert(product);
  }
}
