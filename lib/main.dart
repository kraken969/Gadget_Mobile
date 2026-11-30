import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

import 'data.dart';
import 'screens/shell.dart';
import 'state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  // Never throws: if Firebase isn't configured the app simply runs without sign-in.
  await state.auth.init();
  // Restores wishlist, addresses, orders and theme from the last session.
  await state.load();
  // Picks up photos from assets/images/ (named after product ids). Never throws.
  await loadProductImages();
  runApp(JmApp(state: state));
}

class JmApp extends StatelessWidget {
  const JmApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: state.themeMode,
        builder: (_, mode, __) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Gadget Mobile',
          builder: (context, child) {
            // Respect the OS text size (up to 2x). Product cards grow with the
            // scale (see cardBodyFor); only dense chrome like nav labels is
            // clamped locally. Beyond 2x layouts stop being designed for.
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 2.0)),
              child: child!,
            );
          },
          themeMode: mode,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          scrollBehavior: const _AppScroll(),
          home: const Shell(),
        ),
      ),
    );
  }
}

/// Lets mouse and trackpad drag-scroll too. Physics are left to the platform
/// default (bouncing on iOS/macOS, clamping elsewhere) — forcing a bouncing
/// spring on web/desktop made wheel scrolling feel laggy.
class _AppScroll extends MaterialScrollBehavior {
  const _AppScroll();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      };
}
