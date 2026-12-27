import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/features/pharmacy_item_request/widgets/alternative_medicine_bottom_sheet.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';
import 'package:sixam_mart_store/features/store/domain/services/store_service_interface.dart';

class _FakeService implements StoreServiceInterface {
  final List<String> searches = [];
  @override
  Future<ItemModel?> getItemList({required String offset, required String type, required String search, int? categoryId}) async {
    searches.add(search);
    final List<Item> items = [Item(id: 1, name: 'Napa', stock: 10), Item(id: 2, name: 'Ace', stock: 5)];
    return ItemModel(totalSize: 2, items: items.where((item) => item.name!.toLowerCase().contains(search)).toList());
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(Get.reset);

  late _FakeService service;
  List<Item>? closedWith;

  Future<void> pump(WidgetTester tester, {List<Item> selected = const []}) async {
    tester.view.physicalSize = const Size(2400, 4000);
    addTearDown(tester.view.reset);
    service = _FakeService();
    closedWith = null;
    Get.put<StoreController>(StoreController(storeServiceInterface: service));
    await tester.pumpWidget(GetMaterialApp(home: Scaffold(body: Builder(builder: (context) => TextButton(
      child: const Text('open'),
      onPressed: () async {
        closedWith = await showModalBottomSheet<List<Item>>(
          context: context, isScrollControlled: true,
          builder: (_) => AlternativeMedicineBottomSheet(selected: selected),
        );
      },
    )))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> openList(WidgetTester tester) async {
    await tester.tap(find.text('select_item'));
    await tester.pumpAndSettle();
  }

  testWidgets('the store items load only when the list opens', (tester) async {
    await pump(tester);
    expect(service.searches, isEmpty);
    expect(find.text('alternative_medicine_list'), findsNothing);

    await openList(tester);
    expect(service.searches, ['']);
    expect(find.text('Napa'), findsOneWidget);
    expect(find.text('Ace'), findsOneWidget);
  });

  testWidgets('picking moves an item to the list and Add returns it', (tester) async {
    await pump(tester);
    await openList(tester);
    await tester.tap(find.text('Napa'));
    await tester.pumpAndSettle();

    expect(find.text('alternative_medicine_list'), findsOneWidget);
    expect(find.text('1.'), findsOneWidget);
    expect(find.textContaining('stock_qty  10', findRichText: true), findsOneWidget);

    await openList(tester);
    expect(find.text('Napa'), findsNothing, reason: 'a chosen item is not offered again');
    expect(find.text('Ace'), findsOneWidget);
    expect(find.text('alternative_medicine_list'), findsNothing, reason: 'the open panel takes the space above the buttons');

    await openList(tester);
    expect(find.text('alternative_medicine_list'), findsOneWidget);

    await tester.tap(find.widgetWithText(CustomButtonWidget, 'add'));
    await tester.pumpAndSettle();
    expect(closedWith!.map((item) => item.id), [1]);
  });

  testWidgets('the open panel ends above the buttons, however many items', (tester) async {
    await pump(tester);
    await openList(tester);
    final double buttonsTop = tester.getRect(find.widgetWithText(CustomButtonWidget, 'reset')).top;
    final double panelBottom = tester.getRect(find.byType(ListView).last).bottom;
    expect(panelBottom, lessThan(buttonsTop));
  });

  testWidgets('search sends the typed name', (tester) async {
    await pump(tester);
    await openList(tester);
    await tester.enterText(find.byType(TextField), 'ace');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(service.searches.last, 'ace');
    expect(find.text('Napa'), findsNothing);
    expect(find.text('Ace'), findsOneWidget);
  });

  testWidgets('typing searches after a short pause, without pressing search', (tester) async {
    await pump(tester);
    await openList(tester);
    await tester.enterText(find.byType(TextField), 'nap');
    await tester.pump(const Duration(milliseconds: 100));
    expect(service.searches, [''], reason: 'no request while still typing');

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(service.searches.last, 'nap');
    expect(find.text('Napa'), findsOneWidget);
    expect(find.text('Ace'), findsNothing);
  });

  testWidgets('remove and reset change the list, and closing keeps the earlier one', (tester) async {
    await pump(tester, selected: [Item(id: 1, name: 'Napa'), Item(id: 2, name: 'Ace')]);
    expect(find.text('2.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.cancel_outlined).first);
    await tester.pump();
    expect(find.text('Napa'), findsNothing);
    expect(find.text('1.'), findsOneWidget);

    await tester.tap(find.text('reset'));
    await tester.pump();
    expect(find.text('alternative_medicine_list'), findsNothing);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(closedWith, isNull);
  });
}
