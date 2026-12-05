<div align="center">

# Gadget Mobile

**A premium laptop and smartphone store built with Flutter: one codebase for Android, Web, Windows and tablets.**

[![Flutter](https://img.shields.io/badge/Flutter-3.27%2B-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.6%2B-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20Web%20%7C%20Windows-6D28D9)](#run-it)
[![Live demo](https://img.shields.io/badge/demo-gadgetmobile.vercel.app-000000?logo=vercel)](https://gadgetmobile.vercel.app)

[Live demo](https://gadgetmobile.vercel.app) · [Screenshots](#screenshots) · [Features](#features) · [Run it](#run-it) · [Admin portal](#admin-portal-firestore) · [Architecture](#architecture)

</div>

> [!NOTE]
> **This is a demo store.** Checkout takes no payment and ships nothing, and every checkout and order screen says so.
> The catalogue is sample data (30 products, prices in Thai baht).

## Screenshots

| Home | Product | Checkout | Order tracking |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/home.png" width="200" alt="Home screen with promo banner and products"> | <img src="docs/screenshots/product.png" width="200" alt="Product page with configurations and price"> | <img src="docs/screenshots/checkout.png" width="200" alt="Four-step checkout"> | <img src="docs/screenshots/tracking.png" width="200" alt="Order tracking timeline with courier and tracking number"> |

<p align="center"><b>Admin portal</b></p>
<p align="center">
  <img src="docs/screenshots/admin.png" width="85%" alt="Admin portal overview with order and stock counts">
</p>

## Features

| Area | What you get |
|---|---|
| **Home** | Auto-sliding promo banner (pausable), order tracker, category and brand shortcuts, featured grid, hot deals, popular, new arrivals, recently viewed |
| **Browse and search** | Laptops and Phones tabs, multi-word search ("samsung ultra"), filters for brand, condition and price, four sort orders |
| **Product page** | Photo gallery, storage/RAM configurations with live price, specifications, delivery estimate, similar products, share |
| **Cart** | Quantity stepper, swipe to remove with undo, promo codes (`GM500`, `WELCOME5`) with clear messages when a code doesn't apply |
| **Checkout** | Four steps: address, delivery (standard free / express ฿150), payment, review. Guarded against double orders |
| **Orders** | Live tracking: status timeline with times, courier and tracking number (tap to copy), updates from the store; filters, cancel while processing, buy again |
| **Account** | Email/password and Google sign-in, password reset, address book, wishlist, dark/light theme. Guests can browse, fill a cart and save favourites; placing an order needs an account (when Firebase is set up) |
| **Responsive** | Bottom tabs on phones; on tablets and desktops a collapsible side rail (the GM logo opens it) and two-pane layouts |
| **Admin portal** | Admins (set in Firebase) manage every customer's order (status, courier, tracking number, note), add and edit products, change the Home banners, switch products live or hidden, adjust stock, and see stock status at a glance |
| **Accessibility** | Screen-reader labels, 48 px touch targets, keyboard focus, text scaling up to 2×, WCAG AA colours, reduced-motion support |

## Tech stack

- **Flutter / Dart**: UI for every platform from one codebase
- **State**: Flutter's built-in `ValueNotifier`s (no state-management package)
- **Storage**: `shared_preferences` (localStorage on web), saved **per account**
- **Sign-in**: Firebase Authentication (optional: the app runs in guest mode without it)
- **Catalogue, banners and orders**: Cloud Firestore, live, protected by [security rules](firestore.rules) (optional: built-in products and banners otherwise)
- **Sharing**: `share_plus`
- **Hosting**: Vercel (web)

Only five packages are used beyond Flutter itself: `firebase_core`, `firebase_auth`, `cloud_firestore`, `share_plus` and `shared_preferences`.

## Run it

**Requirements:** Flutter 3.27 or newer (Dart 3.6+).

```bash
git clone https://github.com/kraken969/gadget_mobile.git
cd gadget_mobile
flutter pub get
flutter run                   # pick a device: Android, Chrome or Windows
```

Without Firebase configured, the app starts in **guest mode**: browsing, cart, wishlist and checkout all work, and orders are saved on the device. Sign-in, the admin portal and order tracking need Firebase (below).

### Firebase sign-in (optional)

1. Create a project at [console.firebase.google.com](https://console.firebase.google.com).
2. `dart pub global activate flutterfire_cli`, then run `flutterfire configure` in this folder. This rewrites `lib/firebase_options.dart`.
3. **Authentication → Sign-in method**: enable **Email/Password** and **Google**.
4. **Authentication → Settings → Authorized domains**: add your web address (e.g. `gadgetmobile.vercel.app`), or Google sign-in on the web fails with "domain not authorized".
5. **Android Google sign-in**: add your debug and release **SHA-1 / SHA-256** fingerprints in the project settings.

App ids are `com.example.gadget_mobile` (Android) and `com.example.gadgetMobile` (iOS). Google Play rejects `com.example.*`, so change them to your own domain before publishing, then run `flutterfire configure` again.

### Admin portal (Firestore)

1. Firebase console → **Firestore Database** → **Create database** (production mode, a region near your shoppers, e.g. `asia-southeast1`).
2. Publish the security rules in [`firestore.rules`](firestore.rules): `firebase deploy --only firestore:rules`, or paste the file into **Firestore → Rules → Publish**.
3. Make yourself an admin:
   1. Sign in once in the app (email or Google), so your account exists.
   2. **Authentication → Users**: copy your **User UID**.
   3. **Firestore → Start collection** `admins` → **Document ID** = your UID → add any field (e.g. `email` = your email) → Save.
4. Restart the app and open **Profile → Admin portal**.
5. On first use, tap **Import built-in products** to copy the 30 sample products into Firestore. From then on the shop shows the Firestore catalogue.

| Tab | What it does |
|---|---|
| **Overview** | Orders to ship, in transit, delivered and cancelled, with overdue orders flagged; counts of live, low-stock (5 or fewer), out-of-stock and hidden products; a "needs attention" list |
| **Orders** | Every customer's orders, newest first, live. Filter by status, search by order number, name, phone or tracking number. Open one to change its status, pick a courier, enter the tracking number and leave a note for the customer |
| **Products** | Search and filter, stock − / + buttons, live/hidden switch, add, edit and delete with a live card preview |
| **Banners** | Add, edit, reorder, hide and delete Home banners with a live preview; with none live, the built-in slides show |

#### Order tracking

With Firebase set up, **placing an order needs an account**, so every order can be tracked. The order is saved to `orders/{id}` (numbers look like `GM-261205-7KQ4P`) and appears in the admin Orders tab at once. When the admin saves a change, the customer's **My orders** page updates within seconds: the timeline shows when the order shipped and was delivered, the shipment card shows the courier and tracking number, and any message appears under **Updates**. No email or SMS is sent.

The security rules check each new order instead of trusting the app: the account must be the buyer, each line's price must equal the product's price plus the chosen configuration, quantities must be in stock, the subtotal must add up, the promo code must give exactly its discount and delivery must be ฿0 or ฿150. An order can have up to 10 different products. Customers can only cancel their own order while it is processing; only admins can change status and shipment details; orders are never deleted.

> Customers can order only after the products are in Firestore (step 5), because the rules check prices against them. Without Firebase the app still works offline as before and orders stay on the device, untracked. Stock is not reduced automatically when an order is placed: adjust it in the Products tab.

How it is protected: the portal only appears for accounts with an `admins/{uid}` document, and **the security rules check the same thing on every write**, so hiding the button is not the only lock. Shoppers can read only live products and banners and only their own orders; nobody can create an admin from the app.

Product photos are links (`https://…`). Uploading files would need Firebase Storage, which requires the paid Blaze plan.

> The API keys in `firebase_options.dart` and `google-services.json` identify the app and are **not secrets**. Protect the project by restricting the keys by app/domain in Google Cloud Console and turning on App Check.

## Tests

```bash
flutter analyze
flutter test
```

| Suite | Checks |
|---|---|
| `test/state_test.dart` | Pricing and promo rules, search, cart limits, Buy now vs cart checkout, unique order ids, order history and tracking details, online order numbers, saving and loading, damaged-data recovery, migration from old saves, per-account data |
| `test/catalog_test.dart` | Product and banner storage format, live catalogue updates, unique product ids, the cart following price and stock changes |
| `test/format_test.dart` | Baht formatting, dates, weekend-skipping delivery estimates |
| `test/widget_test.dart` | App boots without Firebase, Android Back returns to Home, the side rail opens and closes from the logo |

## Release builds

```bash
./build_release.sh
```

- **Dart**: compiled ahead of time and tree-shaken; `--obfuscate` with `--split-debug-info` (symbols kept outside the app for crash reports)
- **Android**: R8 minification and resource shrinking (`android/app/build.gradle.kts`, `proguard-rules.pro`), one APK per processor type
- **Web**: minified JavaScript
- **Windows** (on a Windows PC): `flutter build windows --release --obfuscate --split-debug-info=build/debug-info/windows`

### Deploying the web app to Vercel

`vercel.json` runs `vercel_build.sh`, which installs Flutter stable, builds the web app and serves `build/web`. Browsers re-check every file on each visit (unchanged files come back as a quick "not modified"). Flutter keeps the same file names between builds, and the icon font is trimmed to the icons the app uses, so caching assets for a long time would leave new icons blank after a deploy.

If icons are blank after a deploy, the browser still holds an old copy: open DevTools (F12), right-click the reload button and choose **Empty Cache and Hard Reload**.

## Architecture

```mermaid
flowchart TD
    S["Screens<br/>home · catalog · detail · cart · checkout · orders · addresses · profile · auth"]
    W["Shared widgets<br/>product card · product art · header · buttons · grid"]
    A["App state (state.dart)<br/>cart · wishlist · orders · addresses · theme"]
    D["Data and rules<br/>models · data · pricing · format"]
    P["Device storage<br/>shared_preferences"]
    F["Firebase<br/>Auth · Firestore (optional)"]
    S --> W --> A
    A --> D
    A --> P
    A --> F
    A -. "ValueNotifier: redraws only what changed" .-> S
```

**How a tap flows:** a widget calls an `AppState` method → the rules run (stock limits, promo codes) → only the `ValueNotifier` that changed notifies → only its listeners redraw (e.g. the cart badge, not the whole page) → the change is saved 0.4 s later, and immediately when the app goes to the background.

**Data safety:**
- Storage is scoped per account (`guest.*` or `user.<uid>.*`), so signing out never leaves someone else's addresses on screen.
- Orders keep a snapshot of each item, so they still display after a product is removed.
- A saved value that can't be read is backed up to `<key>.corrupt` instead of being overwritten.

### Project structure

```
lib/
├── main.dart            start-up: parallel init, theme, save on background
├── theme.dart           colour palettes (dark/light), spacing and radius tokens
├── typography.dart      text styles (Plus Jakarta Sans)
├── models.dart          Product, CartLine, Address, Order, OrderItem, StatusEvent
├── data.dart            sample catalogue, product lookup, search index, photos
├── pricing.dart         promo codes and delivery fee
├── format.dart          baht, dates, delivery estimates
├── state.dart           app state and per-account saving
├── auth.dart            Firebase sign-in wrapper with friendly errors
├── cloud.dart           Firestore: live catalogue, banners, orders, admin check and actions
├── widgets/             product card and art, header, brand, pills, layout, shared UI
└── screens/             shell, home, catalog, detail, cart, checkout,
    │                    orders, addresses, profile, auth
    └── admin/           admin portal, order manager, product editor, banner editor
firestore.rules          who may read and change products, banners, orders and admins
test/                    unit and widget tests
tools/optimize_images.py converts product photos to small WebP files
```

### Product photos

Put images in `assets/images/`, named after the product id in `lib/data.dart`: `iphone-18-pro-max.webp` is the main photo, and `iphone-18-pro-max-2.webp`, `-3` … form a gallery. Aim for WebP, 1200–1600 px wide, under ~300 KB (`python tools/optimize_images.py` converts originals from `assets/images_src/`). Products without a photo get an illustration drawn in code.

## Performance

- Fine-grained `ValueNotifier`s: tapping a heart redraws only that heart
- Lazy tabs: each tab is built the first time it's opened
- Grids are lazily built slivers with fixed card heights (no layout jumps); only the first six cards animate in
- Photos are decoded at their display size × screen density and cached as layers while scrolling
- Search uses a per-product index built once and is debounced; the price slider filters when released
- Start-up runs Firebase and the photo scan in parallel, with an 8-second Firebase time limit

Measure in **profile mode on a real device**: `flutter run --profile`, then Flutter DevTools → Performance.

## Roadmap

- [x] Admin portal with a live Firestore catalogue and banners
- [x] Orders in Firestore with live status, courier and tracking updates
- [ ] Shopper data in Firestore with security rules (`users/{uid}/…`)
- [ ] Orders created by a Cloud Function that recalculates prices, discounts and stock
- [ ] Real payment provider (then turn off `kDemoCheckout`)
- [ ] Photo uploads to Cloud Storage (Blaze plan)
- [ ] Push or email notifications when an order's status changes
- [ ] Stock reduced automatically when an order is placed (Cloud Function)
- [ ] Wishlist and addresses synced across devices

## Contributing screenshots

Screenshots live in `docs/screenshots/`. In Chrome: open the site, press **F12**, then **Ctrl + Shift + M** for device mode, pick a device (e.g. Pixel 7, DPR 2), and use **⋮ → Capture screenshot**. Use a test account and a made-up address so no personal details appear.

## Credits

- Font: [Plus Jakarta Sans](https://fonts.google.com/specimen/Plus+Jakarta+Sans), SIL Open Font License (`assets/fonts/OFL.txt`)
- Product names belong to their respective brands; prices and stock are sample data.