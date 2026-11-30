import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_mobile/main.dart';
import 'package:gadget_mobile/state.dart';

void main() {
  testWidgets('app boots without Firebase configured', (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    // AuthService.init() is not called here, so the app runs in guest mode.
    await tester.pumpWidget(JmApp(state: AppState()));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Gadget Mobile'), findsWidgets);
  });
}
