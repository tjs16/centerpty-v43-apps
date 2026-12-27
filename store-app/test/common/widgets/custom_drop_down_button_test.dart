import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_drop_down_button.dart.dart';

void main() {
  Future<void> pump(WidgetTester tester, {required bool isCompact}) async {
    await tester.pumpWidget(GetMaterialApp(home: Scaffold(body: Center(child: SizedBox(width: 300, child: CustomDropdownButton(
      hintText: 'hint', isCompact: isCompact, dropdownMenuItems: const [DropdownMenuItem<String>(value: '1', child: Text('one'))], onChanged: (_) {},
    ))))));
  }

  testWidgets('compact is 45 high with its hint and arrow centred and evenly inset', (tester) async {
    await pump(tester, isCompact: true);
    final Rect field = tester.getRect(find.byType(CustomDropdownButton));
    final Rect icon = tester.getRect(find.byIcon(Icons.arrow_drop_down));
    final Rect hint = tester.getRect(find.text('hint'));

    expect(field.height, closeTo(45, 1));
    expect(icon.center.dy, closeTo(field.center.dy, 1));
    expect(hint.center.dy, closeTo(field.center.dy, 1));
    expect(field.right - icon.right, closeTo(15, 3));
    expect(hint.left - field.left, closeTo(15, 3));
  });

  testWidgets('the default style keeps its 30px arrow for the other screens', (tester) async {
    await pump(tester, isCompact: false);
    expect(tester.widget<Icon>(find.byIcon(Icons.arrow_drop_down)).size, 30);
  });
}
