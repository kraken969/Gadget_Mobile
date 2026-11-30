import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_mobile/main.dart';
import 'package:gadget_mobile/state.dart';

void main() {
  Future<AppState> boot(WidgetTester tester, {Size size = const Size(1080, 2200)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    // AuthService.init() is not called here, so the app runs in guest mode.
    final state = AppState();
    await tester.pumpWidget(JmApp(state: state));
    await tester.pump(const Duration(milliseconds: 600));
    return state;
  }

  testWidgets('app boots without Firebase configured', (tester) async {
    await boot(tester);
    expect(find.text('Gadget Mobile'), findsWidgets);
    // No sample orders: the "Track" banner only appears for real orders.
    expect(find.text('Track'), findsNothing);
  });

  testWidgets('system back on another tab returns to Home', (tester) async {
    final state = await boot(tester);
    state.tab.value = 3;
    await tester.pump(const Duration(milliseconds: 300));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(state.tab.value, 0);
  });

  testWidgets('desktop width shows the side rail', (tester) async {
    await boot(tester, size: const Size(3000, 2000)); // 1200 x 800 logical
    expect(find.text('Wishlist'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
