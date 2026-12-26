import 'package:bim493_hw4/models/product.dart';
import 'package:bim493_hw4/providers/product_provider.dart';
import 'package:bim493_hw4/screens/home_screen.dart';
import 'package:bim493_hw4/screens/product_form_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'fake_product_dao.dart';

void main() {
  late FakeProductDao dao;

  setUp(() => dao = FakeProductDao());

  Future<void> openHome(
    WidgetTester tester, {
    Size size = const Size(800, 1200),
    double textScale = 1,
    TextScaler? textScaler,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ProductProvider(dao)..load(),
        child: MaterialApp(
          home: const HomeScreen(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('card shows product details', (tester) async {
    dao = FakeProductDao([
      testProduct('111', name: 'Milk'),
      testProduct('222', name: 'Bread', stock: null),
    ]);
    await openHome(tester);

    expect(find.text('Milk'), findsOneWidget);
    expect(find.textContaining('111'), findsOneWidget);
    expect(find.textContaining('Dairy'), findsNWidgets(2));
    expect(find.text('₺15.00'), findsNWidgets(2));
    expect(find.text('Stock: 5'), findsOneWidget);
    expect(find.text('Stock: Not specified'), findsOneWidget);
  });

  testWidgets('empty database shows message', (tester) async {
    await openHome(tester);

    expect(find.text('No products yet. Tap + to add one.'), findsOneWidget);
  });

  testWidgets('delete asks for confirmation', (tester) async {
    dao = FakeProductDao([testProduct('111')]);
    await openHome(tester);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete "Milk"? This cannot be undone.'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Milk'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Milk'), findsNothing);
    expect(find.text('Product deleted'), findsOneWidget);
  });

  testWidgets('edit opens the filled form and refreshes', (tester) async {
    dao = FakeProductDao([testProduct('111')]);
    await openHome(tester);

    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Product'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('name')), 'Fresh Milk');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.byType(ProductFormScreen), findsNothing);
    expect(find.text('Fresh Milk'), findsOneWidget);
    expect(find.text('Product updated'), findsOneWidget);
  });

  testWidgets('add button opens the form and refreshes', (tester) async {
    await openHome(tester);

    await tester.tap(find.byTooltip('Add product'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('barcode')), '333');
    await tester.enterText(find.byKey(const Key('name')), 'Tea');
    await tester.enterText(find.byKey(const Key('category')), 'Drinks');
    await tester.enterText(find.byKey(const Key('unitPrice')), '40');
    await tester.enterText(find.byKey(const Key('taxRate')), '10');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Tea'), findsOneWidget);
    expect(find.text('₺44.00'), findsOneWidget);
    expect(find.text('Product added'), findsOneWidget);
  });

  for (final size in const [Size(320, 568), Size(812, 375), Size(1280, 800)]) {
    testWidgets('layout has no overflow at $size', (tester) async {
      dao = FakeProductDao([
        testProduct('1234567890123', name: 'Very long product name ' * 4),
        testProduct('222', stock: null),
      ]);
      await openHome(tester, size: size, textScale: 2);

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('cards fit Android 14 large fonts', (tester) async {
    dao = FakeProductDao([testProduct('111')]);
    await openHome(tester, textScaler: const _Android14Scaler());

    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Product'), findsOneWidget);
  });

  testWidgets('database error on delete shows message', (tester) async {
    dao = _FailingDao([testProduct('111')]);
    await openHome(tester);
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(
      find.text('Could not delete the product. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Milk'), findsOneWidget);
  });

  testWidgets('database error on search shows message', (tester) async {
    dao = _FailingDao([testProduct('111')]);
    await openHome(tester);
    await tester.enterText(find.byKey(const Key('search')), '111');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    expect(
      find.text('Could not search products. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('wide screen shows more columns', (tester) async {
    dao = FakeProductDao([
      testProduct('111', name: 'Milk'),
      testProduct('222', name: 'Bread'),
    ]);

    await openHome(tester, size: const Size(1280, 800));
    expect(
      tester.getTopLeft(find.text('Milk')).dy,
      tester.getTopLeft(find.text('Bread')).dy,
    );

    await openHome(tester, size: const Size(320, 800));
    expect(
      tester.getTopLeft(find.text('Milk')).dy,
      lessThan(tester.getTopLeft(find.text('Bread')).dy),
    );
  });

  group('search', () {
    const notFound = 'Product not found. Would you like to add a new product?';
    final searchField = find.byKey(const Key('search'));

    setUp(() {
      dao = FakeProductDao([
        testProduct('111', name: 'Milk'),
        testProduct('222', name: 'Bread'),
      ]);
    });

    Future<void> search(WidgetTester tester, String barcode) async {
      await tester.enterText(searchField, barcode);
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
    }

    String searchText(WidgetTester tester) =>
        tester.widget<TextField>(searchField).controller!.text;

    testWidgets('found barcode shows only that product', (tester) async {
      await openHome(tester);
      expect(find.text('Show all products'), findsNothing);

      await search(tester, '111');
      expect(find.text('Milk'), findsOneWidget);
      expect(find.text('Bread'), findsNothing);

      await tester.tap(find.text('Show all products'));
      await tester.pumpAndSettle();
      expect(find.text('Milk'), findsOneWidget);
      expect(find.text('Bread'), findsOneWidget);
      expect(searchText(tester), isEmpty);
    });

    testWidgets('keyboard search action works like the button', (tester) async {
      await openHome(tester);
      await tester.enterText(searchField, '111');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(find.text('Bread'), findsNothing);
    });

    testWidgets('unknown barcode: No leaves the grid unchanged', (
      tester,
    ) async {
      await openHome(tester);
      await search(tester, '999');
      expect(find.text(notFound), findsOneWidget);

      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();
      expect(find.text(notFound), findsNothing);
      expect(find.text('Milk'), findsOneWidget);
      expect(find.text('Bread'), findsOneWidget);
    });

    testWidgets('unknown barcode: Yes opens the add form', (tester) async {
      await openHome(tester);
      await search(tester, '00999');
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();

      expect(find.text('Add Product'), findsOneWidget);
      expect(find.text('00999'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('name')), 'Tea');
      await tester.enterText(find.byKey(const Key('category')), 'Drinks');
      await tester.enterText(find.byKey(const Key('unitPrice')), '40');
      await tester.enterText(find.byKey(const Key('taxRate')), '10');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Tea'), findsOneWidget);
      expect(find.text('Milk'), findsOneWidget);
      expect(searchText(tester), isEmpty);
      // The keyboard must not open again and cover the new product.
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('empty search shows message until typing', (tester) async {
      await openHome(tester);
      await search(tester, '');
      expect(find.text('Please enter a barcode'), findsOneWidget);

      await tester.enterText(searchField, '1');
      await tester.pumpAndSettle();
      expect(find.text('Please enter a barcode'), findsNothing);
    });

    for (final size in const [Size(320, 568), Size(812, 375)]) {
      testWidgets('active search has no overflow at $size', (tester) async {
        await openHome(tester, size: size, textScale: 2);
        await search(tester, '111');

        expect(find.text('Show all products'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}

class _FailingDao extends FakeProductDao {
  _FailingDao(super.initial);

  @override
  Future<Product?> findByBarcode(String barcodeNo) => throw Exception('error');

  @override
  Future<void> delete(String barcodeNo) => throw Exception('error');
}

/// Android 14 and later enlarge small text but leave large text unchanged.
class _Android14Scaler extends TextScaler {
  const _Android14Scaler();

  @override
  double scale(double fontSize) => fontSize < 30 ? fontSize * 2 : fontSize;

  @override
  double get textScaleFactor => 2;
}
