# Gadget Mobile — Laptop & Phone Store (Flutter)

Premium dark/light shopping app that sells only laptops and mobile phones.
Products show your own photos when you add them (see *Product photos*); otherwise a painted illustration is used.

## Run

```bash
cd gadget_mobile
flutter create . --platforms=android,ios,web   # generates platform folders once
flutter pub get
flutter run --release                          # profile/release for true performance
```

Requires Flutter 3.27+ (Dart 3.6+).

## Structure

```
lib/
  main.dart            app + theme switching
  theme.dart           design tokens (dark & light palettes)
  models.dart          Product, Variant, CartLine
  data.dart            sample catalogue (replace with your API)
  state.dart           ValueNotifier-based cart / wishlist / theme / tab
  widgets/             product art painter, product card, shared UI
  screens/             shell (nav), home, catalog, detail, cart, profile
```

## Features

- Home: promo banners, active-order tracker, featured, hot deals, brands, recently viewed
- Laptops / Phones tabs with search, condition, brand and sort filters
- Product detail with configurations, specs, similar items, share
- Cart with promo codes (`ZAW500`, `WELCOME5`) and checkout (address, delivery, payment)
- My orders: filters, tracking timeline, cancel, buy again
- Addresses: add / edit / delete / set default, picked at checkout
- Responsive: bottom bar on phones, side rail + two-column layouts on tablet/desktop

Orders, addresses and favourites live in memory (sample data is seeded in `state.dart`);
persist them with your backend or `shared_preferences`.

## Product photos

1. Put images in `assets/images/` (JPG/PNG/WebP, ~1000–1600px wide, under ~300 KB).
2. Name each file after the product id in `lib/data.dart`:
   `iphone-18-pro-max.jpg` is the main photo; `iphone-18-pro-max-2.jpg`, `iphone-18-pro-max-3.jpg` … become a swipeable gallery.
3. **Stop and re-run the app** (hot reload does not pick up new assets).

Online photos also work: `kProductImages['hp-df-g2'] = ['https://…/a.jpg'];` in `lib/data.dart`.
Products without a photo keep the painted illustration.

## Firebase Authentication setup

The app runs without Firebase (guest mode); sign-in activates once you connect a project.

1. Create a project at https://console.firebase.google.com
2. `dart pub global activate flutterfire_cli`
3. From this folder: `flutterfire configure` — pick your project and platforms.
   This **overwrites `lib/firebase_options.dart`** with your real config.
4. Firebase console → Authentication → Sign-in method → enable **Email/Password** and **Google**.
5. Platform notes
   - **Web:** `localhost` is an authorised domain by default; add your production domain later.
   - **Android:** set `minSdk = 23` (Firebase Auth requirement) in `android/app/build.gradle(.kts)`.
     For Google sign-in add your debug/release **SHA-1 and SHA-256** in Project settings, then
     re-run `flutterfire configure` to refresh `google-services.json`.
   - **iOS:** `flutterfire configure` adds `GoogleService-Info.plist`; open `ios/Runner.xcworkspace`
     once so Xcode registers it.
6. `flutter pub get && flutter run`

Flow: Profile → *Sign in / Create account*. When Firebase is connected, checkout asks shoppers to
sign in (or *Continue as guest*). Orders, addresses and wishlist are still local to the device —
store them in Firestore keyed by `auth.user.value!.uid` when you are ready.

## Performance notes

- **Always judge smoothness in release/profile mode.** `flutter run -d chrome` is a *debug* build
  (several times slower, especially on web). Use `flutter run -d chrome --release`
  (or `--wasm --release`), and `flutter run --profile` on a real phone.

- Fine-grained `ValueNotifier`s: toggling a heart or adding to cart rebuilds only that widget/badge.
- Product art is a `CustomPaint` marked `isComplex` inside a `RepaintBoundary` so the engine caches
  the raster; no blur filters are used (they are slow on web).
- Entrance animations only run for the first screenful of a grid, never while scrolling.
- Grids use `SliverGrid` builders with fixed `mainAxisExtent` (no layout reflow), `cacheExtent` tuned.
- Bottom-nav tabs are built lazily and kept alive with `IndexedStack`.
- Hero transitions per list (unique tag prefixes) and `const` widgets throughout.

## Next steps

Swap `data.dart` for a REST/Firebase source, replace `CustomPaint` art with `CachedNetworkImage`,
and wire real auth/payment where marked "demo".


## Typography

Font: **Plus Jakarta Sans** (bundled in `assets/fonts/`, weights 400-800, SIL OFL licence).
All text styles live in `lib/typography.dart` (`AppText.title`, `.productName`, `.price`,
`.button`, `.nav`, `.caption` ...). Use these instead of inline `TextStyle(fontSize: ...)`.
Thai/Burmese letters are not in the font and use the system fallback automatically.

## Performance notes

- Test scrolling in **profile** mode on a real phone: `flutter run --profile` (debug and
  `flutter run -d chrome` are much slower than release). Open DevTools > Performance and look
  for frames over 16 ms (60 Hz) / 8 ms (120 Hz).
- Product photos are decoded at the displayed size (480 px for cards, 900 px detail, 200-300 px
  thumbnails), faded in over a placeholder, and the image area has a fixed size so nothing shifts.
- Convert photos to WebP before bundling: put originals in `assets/images_src/` and run
  `python tools/optimize_images.py`.
