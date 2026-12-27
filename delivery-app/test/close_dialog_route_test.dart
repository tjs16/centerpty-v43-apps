import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart_delivery/helper/ride_helper.dart';

void main() {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  late Route<void> dialog;

  Future<void> openDialog(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(navigatorKey: navigatorKey, home: const Text('bill')));
    dialog = DialogRoute<void>(context: navigatorKey.currentContext!, builder: (_) => const Text('dialog'));
    navigatorKey.currentState!.push(dialog);
    await tester.pumpAndSettle();
  }

  testWidgets('closes the dialog when it is on top', (tester) async {
    await openDialog(tester);

    RideHelper.closeDialogRoute(dialog);
    await tester.pumpAndSettle();

    expect(find.text('dialog'), findsNothing);
    expect(find.text('bill'), findsOneWidget);
  });

  testWidgets('leaves a screen opened over the dialog, and back does not find the dialog', (tester) async {
    await openDialog(tester);
    navigatorKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => const Text('next screen')));
    await tester.pumpAndSettle();

    RideHelper.closeDialogRoute(dialog);
    await tester.pumpAndSettle();
    expect(find.text('next screen'), findsOneWidget);

    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('dialog'), findsNothing);
    expect(find.text('bill'), findsOneWidget);
  });

  testWidgets('does nothing when a replacement already took the dialog away', (tester) async {
    await openDialog(tester);
    navigatorKey.currentState!.pushReplacement(MaterialPageRoute<void>(builder: (_) => const Text('next screen')));
    await tester.pumpAndSettle();

    RideHelper.closeDialogRoute(dialog);
    await tester.pumpAndSettle();

    expect(find.text('next screen'), findsOneWidget);
  });
}
