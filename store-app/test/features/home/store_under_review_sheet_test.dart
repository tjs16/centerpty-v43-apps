import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/features/home/widgets/provider/store_under_review_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('the button swaps the review sheet for the store details screen of that store', (tester) async {
    String? openedStoreId;
    await tester.pumpWidget(GetMaterialApp(
      home: const Scaffold(),
      getPages: [
        GetPage(name: RouteHelper.providerStoreDetails, page: () {
          openedStoreId = Get.parameters['store_id'];
          return const Scaffold(body: Text('store details'));
        }),
      ],
    ));
    showCustomBottomSheet(child: const StoreUnderReviewBottomSheetWidget(storeId: 327));
    await tester.pumpAndSettle();

    await tester.tap(find.text('view_store_request'));
    await tester.pumpAndSettle();

    expect(find.byType(StoreUnderReviewBottomSheetWidget), findsNothing);
    expect(find.text('store details'), findsOneWidget);
    expect(openedStoreId, '327');
  });
}
