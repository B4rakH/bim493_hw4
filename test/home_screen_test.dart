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
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ProductProvider(dao)..load(),
        child: const MaterialApp(home: HomeScreen()),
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
}
