import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:flutter_shop/app.dart';
import 'package:flutter_shop/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    // Hive asks path_provider for a folder, and tests have no platform side to
    // answer.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.path,
        );
    // Opened in memory first, so StorageService picks up this box and the test
    // starts with no orders and writes no files.
    await Hive.openBox<String>('orders_box', bytes: Uint8List(0));
    await StorageService().initialize();
  });

  tearDown(Hive.close);

  testWidgets('Shop flow supports cart, shipping, and fake purchase', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byKey(const Key('cart-count')), findsOneWidget);
    expect(find.text('Cart: 0'), findsOneWidget);

    await tester.tap(find.text('Add').first);
    await tester.pump();
    // The app shows a spinner for 800 ms before the item lands in the cart.
    expect(find.text('Cart: 0'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Cart: 1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('open-cart-button')));
    await tester.pumpAndSettle();
    expect(find.text('Your Cart (1)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('increase-Classic Tee')));
    await tester.pump();
    expect(find.byKey(const Key('qty-Classic Tee')), findsOneWidget);
    expect(find.text('Your Cart (2)'), findsOneWidget);

    await tester.tap(find.text('Express (1-2 days)'));
    await tester.pump();
    expect(find.text('\$9.99'), findsWidgets);

    await tester.scrollUntilVisible(
      find.byKey(const Key('purchase-button')),
      200,
    );
    await tester.tap(find.byKey(const Key('purchase-button')));
    await tester.pumpAndSettle();
    expect(find.text('Purchase complete'), findsOneWidget);

    await tester.tap(find.text('Back to catalog'));
    await tester.pumpAndSettle();
    expect(find.text('Cart: 0'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    final savedOrders = await StorageService().getAllOrders();
    expect(savedOrders, hasLength(1));
    expect(find.text('Order #${savedOrders.single.id}'), findsOneWidget);
  });
}
