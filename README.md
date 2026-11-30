# Gadget Mobile — Laptop & Phone Store (Flutter)

A premium dark/light shopping app for laptops and smartphones. It runs on
Android, Web, Windows and tablets. **It is a demo store: checkout takes no
payment and ships nothing**, and every checkout and order screen says so.

## Run

```bash
flutter pub get
flutter run                      # debug
flutter run --profile            # judge performance on a real phone in profile/release
flutter run -d chrome --release
```

Requires Flutter 3.27+ (Dart 3.6+).

## Structure

```
lib/
  main.dart            start-up (parallel init), theme switching, lifecycle save
  theme.dart           Palette (dark/light), Space and Radii tokens
  typography.dart      AppText type scale (Plus Jakarta Sans)
  models.dart          Product, Variant, CartLine, Address, Order, OrderItem (snapshot)
  pricing.dart         promo codes, delivery fee (display-side estimate)
  format.dart          baht, dates, delivery estimates (plain Dart)
  data.dart            sample catalogue, product lookup and search index, photos
  state.dart           ValueNotifier state + per-account local persistence
  auth.dart            Firebase Authentication wrapper (optional)
  widgets/             product card/art, header, brand, pills, layout, shared UI
  screens/             shell (nav), home, catalog, detail, cart, checkout,
                       orders, addresses, profile, auth
test/                  unit tests (pricing, formatting, cart, orders, persistence, accounts)
                       and widget tests (boot, back navigation, wide layout)
```

## Features

- Home: banners, active-order tracker, featured grid, hot deals, popular,
  brands, new arrivals, recently viewed
- Laptops / Phones tabs with multi-word search, condition, brand, price and sort filters
- Product detail with configurations, specs, similar products, share
- Cart with promo codes (`GM500`, `WELCOME5`) and a 4-step checkout
- Orders: filters, tracking timeline, cancel, buy again
- Addresses: add / edit / delete / set default, picked at checkout
- Wishlist (header heart on phones, side rail on wide screens)
- Responsive: bottom bar on phones, side rail and two-pane layouts from 840 px
- Android back from any tab returns to Home before leaving the app

## Data and accounts

Cart, wishlist, addresses, orders and recently viewed items are saved on the
device (`shared_preferences`, localStorage on web) **per account**: a signed-in
user's data is stored under their uid and guests share a "guest" scope.
Signing in or out swaps the data, so one person never sees another person's
addresses. A guest who signs in keeps the cart and wishlist they built.

Saved data that can't be read is copied to `<key>.corrupt` instead of being
overwritten. Orders store a snapshot of each item (name, variant, price), so
they still display after a product is removed from the catalogue.

## Backend status

Firebase is used for **sign-in only** (email/password, Google, password
reset). Without `flutterfire configure` the app runs in guest mode. Windows
has no Firebase options and always runs in guest mode.

Before taking real orders, the following must move to a server (Firestore +
Cloud Functions), because the device can't be trusted with them: prices,
discounts, delivery fees, stock and promo-code limits. Orders should be
created by a function that recomputes the total. User data should sit under
`users/{uid}/…` with security rules that allow `request.auth.uid == uid` only.
Until then `kDemoCheckout` (in `screens/checkout.dart`) stays `true`.

The Firebase API keys in `firebase_options.dart` / `google-services.json`
identify the app and are not secrets. Restrict them by app and domain in
Google Cloud Console and enable App Check.

## Firebase Authentication setup

1. Create a project at https://console.firebase.google.com
2. `dart pub global activate flutterfire_cli`
3. From this folder: `flutterfire configure`. This overwrites `lib/firebase_options.dart`.
4. Firebase console → Authentication → Sign-in method → enable **Email/Password** and **Google**.
5. Android: `minSdk = 23`, and add your debug/release **SHA-1 and SHA-256** for Google sign-in.

App ids: Android `com.example.gadget_mobile`, iOS `com.example.gadgetMobile`.
After changing an id, register the app under the new id in the Firebase
console and re-run `flutterfire configure`, so that `google-services.json`
and `firebase_options.dart` match it. Google Play rejects `com.example.*`
ids, so pick your own domain (e.g. `com.yourname.gadgetmobile`) before release.

## Product photos

1. Put images in `assets/images/` named after the product id in `lib/data.dart`:
   `iphone-18-pro-max.webp` is the main photo; `iphone-18-pro-max-2.webp` … form a gallery.
2. Prefer WebP, ~1200–1600 px wide, under ~300 KB: put originals in
   `assets/images_src/` and run `python tools/optimize_images.py`.
3. Stop and re-run the app (hot reload doesn't pick up new assets).

Online photos: `addProductImages('hp-omnibook-5', ['https://…/a.webp']);`.
Products without a photo use a painted illustration.

## Release builds (small and minified)

```bash
./build_release.sh
```

- **Dart** is compiled ahead of time and tree-shaken (unused code is left
  out). `--obfuscate` shortens names, and `--split-debug-info` keeps the
  symbols outside the app so crash reports can still be read.
- **Icons:** only the Material icons the app uses are bundled.
- **Android:** R8 minifies Java/Kotlin and removes unused resources
  (`android/app/build.gradle.kts`, `proguard-rules.pro`). `--split-per-abi`
  makes one smaller APK per processor type; Play builds them from the app bundle.
- **Web:** release builds minify the JavaScript.
- **Photos:** WebP, decoded at display size.

The Dart source itself is kept readable: the compiler already removes
everything that minifying the source would, so shrinking the source text by
hand would make the app no smaller or faster.

## Performance notes

- Measure in **profile** mode on a real phone (`flutter run --profile`, DevTools →
  Performance). Debug builds and `flutter run -d chrome` are much slower.
- Fine-grained `ValueNotifier`s: a heart or cart change rebuilds only that widget.
- Grids are `SliverGrid` builders with a fixed `mainAxisExtent`; entrance
  animations run only for the first six cards.
- Photos are decoded at their displayed size × device pixel ratio (rounded to
  128 px), fade in over a fixed-size backdrop, and never shift layout.
- The price slider filters on release, not on every drag tick. Search is
  debounced and matches a per-product index built once.
- Start-up runs Firebase init and the photo scan in parallel; Firebase has an
  8-second timeout so a slow network can't hold the first frame.

## Typography

Plus Jakarta Sans (bundled, weights 400–800, SIL OFL). Use the styles in
`lib/typography.dart` (`AppText.*`) and the tokens in `lib/theme.dart`
(`Space`, `Radii`, `context.pal`) instead of inline values. Thai and Burmese
fall back to the system font automatically.
