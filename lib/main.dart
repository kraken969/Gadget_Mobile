import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data.dart';
import 'screens/shell.dart';
import 'state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  // Independent start-up work runs in parallel; none of it throws.
  // Firebase (sign-in) has a timeout, so a slow network can't hold the first
  // frame for long: the app then simply runs in guest mode.
  await Future.wait([state.auth.init(), loadProductImages()]);
  // Shows the cached cloud catalogue (if any) before saved carts are read
  // against it, then follows Firestore live.
  await state.cloud.start();
  // Needs to know who is signed in, so it runs after auth.
  await state.load();
  runApp(JmApp(state: state));
}

class JmApp extends StatefulWidget {
  const JmApp({super.key, required this.state});
  final AppState state;

  @override
  State<JmApp> createState() => _JmAppState();
}

class _JmAppState extends State<JmApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Save pending changes before the OS may kill a backgrounded app.
    _lifecycle = AppLifecycleListener(
      onHide: widget.state.flush,
      onPause: widget.state.flush,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return AppScope(
      state: state,
      child: CatalogScope(
        catalog: catalog,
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
            final dark = Theme.of(context).brightness == Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
                  .copyWith(statusBarColor: Colors.transparent),
              child: MediaQuery(
                data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 2.0)),
                child: child!,
              ),
            );
          },
          themeMode: mode,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          scrollBehavior: const _AppScroll(),
          home: const Shell(),
        ),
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
