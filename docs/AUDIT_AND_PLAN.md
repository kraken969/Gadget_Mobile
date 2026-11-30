# Gadget Mobile — Code Audit & Production Plan

Status: **audit + plan only. No application code has been changed for this document.**
Scope: Flutter app in `mart/` of `kraken969/gadget_mobile` (same code as the working copy audited here).

> Verification note: Flutter/Dart cannot be installed in the environment used for this audit, so every
> finding below comes from reading the source, not from running the app. Items marked *(verify)* depend on
> things I could not see (your Firebase console, your local `firebase_options.dart`).

---

## 1. Executive summary

The app is a polished **front-end prototype**: ~8,500 lines of Dart, a consistent design system, responsive
layouts, and a working UI for cart, checkout, orders, addresses and auth. But there is **no backend behind it**:

* All products are a hard-coded `const` list (`lib/data.dart`, 30 items).
* Cart, wishlist, orders, addresses, recently-viewed and coupons live only in memory (`lib/state.dart`) and
  are lost on every restart.
* Firebase is used for **sign-in only**. Nothing is stored per user.
* Prices, discounts, delivery fees and stock are decided **on the device**, so they can't be trusted.
* "Orders" are created locally; no payment, no stock change, no server record.

That is the right shape for a UI prototype and the wrong shape for production. The good news: the UI layer is
mostly reusable. The work is to put **repositories and a secured Firestore/Storage/Functions backend** under it,
and to split the single `AppState` object into focused controllers, without redesigning any screen.

**Biggest risks today (in order):**
1. Money logic on the client (prices, coupons, shipping, totals) → must move to the server before real orders.
2. No persistence → every user loses cart, wishlist, addresses, orders on restart.
3. Fake data shown to real users (`_seed()` injects a "Sample Customer" address and two fake orders).
4. No security rules / roles yet (nothing to protect today, which means none have been designed or tested).
5. Android package ID `com.example.jm505_store` is a placeholder; changing it later breaks Firebase and Play setup.

---

## 2. What exists today (inventory)

| Area | Implementation | Production-ready? |
|---|---|---|
| UI / design system | `theme.dart`, `typography.dart`, `widgets/*`, Plus Jakarta Sans, dark/light, responsive | **Yes** (keep) |
| Navigation | `Shell` + `IndexedStack`, pushed routes via `constrainedRoute` | Adequate; no deep links / URLs on web |
| State | `AppState` (234 lines): ValueNotifiers + `AppScope` InheritedWidget | Fine for a prototype; too coupled (see §4) |
| Catalogue | `kProducts` const list + `productById()` | **No** (static) |
| Search / filters | Client-side over the static list (`_Filters` in `catalog.dart`) | Works; needs a data source |
| Auth | `AuthService` over Firebase Auth: email/password, Google, reset, sign-out | Mostly; verification not enforced |
| Cart / coupons | In memory; coupons `ZAW500`, `WELCOME5` hard-coded in `state.dart` | **No** |
| Wishlist, recent | In memory | **No** |
| Addresses | In memory, validated form (`addresses.dart`) | UI yes, storage no |
| Orders / tracking | In memory; sequential local ID `GM-24xxx`; status never changes | **No** |
| Payment | UI list only; checkout says "Demo checkout — no payment was taken." | **No** |
| Reviews / compare | Rating & review count are static numbers; no compare | Missing |
| Admin | None | Missing |
| Tests | 1 smoke test (`test/widget_test.dart`) | Minimal |
| CI | None | Missing |

Dependencies: `firebase_core`, `firebase_auth`, `flutter_lints` only. **There are no unnecessary dependencies**;
the plan below adds only what each milestone needs.

---

## 3. Findings

Severity: **P0** blocks production · **P1** must fix before launch · **P2** should fix · **P3** nice to have.

### 3.1 Security & integrity

| # | Sev | Finding | Evidence | Fix (milestone) |
|---|---|---|---|---|
| S1 | P0 | Prices, discounts, shipping and totals are computed on the client and would be trusted by any backend that simply stores the order. A modified client could order a ฿59,900 phone for ฿1. | `state.dart` `placeOrder`, `discountFor`; `checkout.dart:88` | Server-side `createOrder` (Cloud Function) recomputes everything from Firestore (M5) |
| S2 | P0 | Coupons are hard-coded in the app binary (and named after an old brand, `ZAW500`). Anyone can read them; limits can't be enforced. | `state.dart` `couponInfo` | `coupons` collection, validated server-side with usage limits (M5) |
| S3 | P0 | Stock is only a client-side clamp on a static number; two buyers can both "buy the last unit". | `state.dart` `add`/`setQty` | Stock decrement inside a Firestore transaction in `createOrder` (M5) |
| S4 | P1 | No Firestore/Storage rules exist yet. Defaults (test mode) would be wide open. | — | Rules designed + emulator-tested before any data is written (M1–M2) |
| S5 | P1 | No App Check; API keys in `google-services.json`/`firebase_options.dart` are public by design but unrestricted keys can be abused. | repo `android/app/google-services.json` | Restrict keys by app, enable App Check (M7) |
| S6 | P1 | Email verification mail is sent on sign-up but never shown, resent or required. | `auth.dart:79` only | Verification banner + resend; require verified email to place orders (M2) |
| S7 | P1 | Guests can check out; guest orders can't be retrieved or protected. | `cart.dart:33`, `state.dart` `guestCheckout` (plain bool) | Anonymous Firebase auth for guests; require a real, verified account at checkout (M2) |
| S8 | P1 | Admin concept absent; when added, role must never come from client data. | — | Custom claims `admin: true`, set only via Admin SDK script (M6) |
| S9 | P2 | Sign-out does not clear user-scoped state (cart, orders, addresses). | `auth.dart` `signOut`, `profile.dart` | Controllers reset on auth change (M2/M3) |
| S10 | P2 | `firebase_options.dart` in the GitHub repo is a placeholder (no API key), so **Vercel builds run in guest mode** unless you commit your generated file. | repo `mart/lib/firebase_options.dart` | Commit generated file (public keys are fine) (M0) *(verify locally)* |
| S11 | P2 | Android debug SHA-1/256 missing in Firebase → "package certificate hash" error on sign-up. | `google-services.json` has no `certificate_hash` | Register fingerprints; add release + Play signing keys later (M0/M7) |

### 3.2 Data & persistence

| # | Sev | Finding | Evidence | Fix |
|---|---|---|---|---|
| D1 | P0 | Nothing persists: cart, wishlist, orders, addresses, recent items, theme. | `state.dart` (all `ValueNotifier` only) | Firestore per-user data (M3); theme in local prefs |
| D2 | P0 | `_seed()` injects a fake address and 2 fake orders for **every** session, including signed-in users. | `state.dart:181-230` | Remove; empty states already exist |
| D3 | P1 | Order IDs come from a local counter starting at 24102; resets on each launch → duplicates. | `state.dart` `_orderSeq` | Server-assigned sequential number via counter doc in a transaction (M5) |
| D4 | P1 | `Product` is a `const` class holding Flutter `Color`s and used directly by UI and `Order.items`. It can't be deserialised from Firestore as-is, and orders keep live `Product` references instead of immutable snapshots. | `models.dart` | Data-only domain entities + mapper layer; `OrderItem` stores a snapshot (id, name, variant, unit price, image) (M1/M5) |
| D5 | P1 | Stock is per product, but variants (storage sizes) are separate SKUs. | `models.dart` `Variant` has no stock/SKU | `variants[]` with `sku`, `stock`, `priceDelta` (M1) |
| D6 | P2 | Delivery fee `150` duplicated in two places. | `checkout.dart:88,110`, `state.dart:155` | Single config doc `config/shipping` read by server (M5) |
| D7 | P2 | Rating/review counts are static numbers, not derived from reviews. | `data.dart` | Reviews collection + aggregate fields (M4) |

### 3.3 Architecture & code quality

| # | Sev | Finding | Evidence | Fix |
|---|---|---|---|---|
| A1 | P1 | `AppState` is a god-object: cart, coupons, favorites, theme, tab index, orders, addresses, recent, auth, guest flag, order sequence. Hard to test, hard to back with Firestore. | `state.dart` | Split into controllers backed by repository interfaces (M0–M3) |
| A2 | P1 | UI reads `kProducts`/`productById` directly in 6 files. | home (7), catalog (3), detail, profile, auth, product_card | `ProductRepository` + catalogue controller; UI never imports `data.dart` |
| A3 | P2 | No loading / error / offline states anywhere because data was synchronous. | whole UI | `Loadable<T>` state + skeletons, retry, offline banner (M1) |
| A4 | P2 | No error taxonomy; `AuthService._run` maps errors well, but nothing equivalent for data. | `auth.dart` | `AppException` + Firebase error mapper (M0) |
| A5 | P2 | Duplicated widgets: `SectionHeader` (common) vs `_SectionTitle` (home); `FilterPill` (catalog) vs `_Pill` (home); `ChipRow` legacy but still used by orders; theme toggle in header and sidebar; old-price/strike-through styling done two different ways (`AppText.priceOld` in the card, inline in the detail page). | grep | Consolidate during the milestone that touches each screen |
| A6 | P2 | `guestCheckout` is a plain `bool`, not observable. | `state.dart:27` | Replaced by anonymous-auth state (M2) |
| A7 | P2 | `AuthService.dispose()` is never called. | `auth.dart` | Owned by a session controller with lifecycle (M2) |
| A8 | P3 | 42 hard-coded `Color(0x…)` values outside `theme.dart`. | grep | Move to `Palette` tokens opportunistically |
| A9 | P3 | `ProductArt` carries both painted illustration and photo logic (480 lines). Fine now; painted art is a placeholder once real photos exist. | `product_art.dart` | Keep as fallback only |

### 3.4 Product gaps vs. your requirements

| # | Sev | Gap | Milestone |
|---|---|---|---|
| G1 | P1 | No payment integration (only a label) | M5 |
| G2 | P1 | Order tracking is a static timeline; status never changes | M5/M6 |
| G3 | P1 | No admin (products, images, inventory, orders, categories) | M6 |
| G4 | P2 | No product comparison | M4 |
| G5 | P2 | No reviews / ratings submission | M4 |
| G6 | P2 | Profile "Payment methods" and orders "Support chat" are "Coming soon" stubs | M5 (decide scope) |
| G7 | P2 | Categories are a Dart `enum` (laptop/phone), not data | M1/M6 |
| G8 | P3 | UI strings are hard-coded English; you work in Thai/Burmese too | M7 (l10n) |
| G9 | P3 | No `Semantics` widgets at all (0 found) — accessibility not addressed | M7 |
| G10 | P3 | Web has no URLs per product (no deep links/SEO) | M7 (go_router decision) |

### 3.5 Testing & delivery

* 1 smoke test, zero logic tests. Pricing, coupons, mappers and rules are exactly the code that must be tested.
* No CI (`flutter analyze`, `flutter test`, rules tests).
* `analysis_options.yaml` uses the default lints only.

---

## 4. Evaluation of existing UI & state management

**Correct and worth keeping**
* Fine-grained `ValueNotifier` + `ValueListenableBuilder` is idiomatic and fast; only the widgets that care rebuild.
* `AppScope.of()` intentionally uses `getInheritedWidgetOfExactType` with `updateShouldNotify => false` (a
  service-locator style; no accidental rebuilds). Acceptable.
* Lazy `IndexedStack` tabs, width-derived card heights, image decode sizes, RepaintBoundary use — all sound.
* Forms (`addresses.dart`, `auth.dart`) already validate and show busy/error states.

**Needs change for production**
* One state object for everything → split by feature (see §5).
* UI methods call state **synchronously** (`s.add(...)`, `s.placeOrder(...)` returns an `Order` immediately).
  With a backend these become `Future`s with loading/error handling; the call sites in `cart.dart`,
  `checkout.dart`, `addresses.dart`, `orders.dart`, `detail.dart`, `product_card.dart` change signature.
  This is the main UI-side cost of the migration and is contained.
* No state-management package is needed. Adding Riverpod/Bloc now would be a rewrite for little gain
  (the "no unnecessary dependencies" rule). Revisit only if controllers grow unwieldy.

---

## 5. Target architecture (incremental, not a rewrite)

```
lib/
  core/            AppException, Result/Loadable, firebase_error_mapper, formatters (baht), clock
  domain/          entities (Product, Variant, Category, CartLine, Order, OrderItem, Address, Review, Coupon)
                   repositories/ (abstract: ProductRepository, CartRepository, WishlistRepository,
                                  AddressRepository, OrderRepository, ReviewRepository, AdminRepository, AuthRepository)
                   services/ pricing (display-only estimate; server is authoritative)
  data/            firestore/ DTO mappers + implementations of the repositories
                   storage/ ImageStorageService
                   fake/    in-memory implementations (tests, offline demo, emulator-less dev)
  features/        catalog/ cart/ wishlist/ checkout/ orders/ account/ reviews/ compare/ admin/
                     each: controller (ChangeNotifier/ValueNotifier) + screens (moved from lib/screens)
  widgets/ theme.dart typography.dart     (unchanged design system)
firebase/          firestore.rules  storage.rules  firestore.indexes.json  functions/  tests/  seed/
```

Rules of the migration:
1. Introduce repository **interfaces first**, with an in-memory implementation that reproduces today's behaviour.
   The app keeps working and the UI can be switched over screen by screen.
2. Add Firestore implementations behind the same interfaces.
3. Remove `AppState` fields one controller at a time; `AppScope` remains the single lookup point.
4. No new DI or state package.

---

## 6. Backend design

### 6.1 Firestore (region **asia-southeast1 / Singapore** recommended for Thailand; cannot be changed later)

```
categories/{categoryId}        name, slug, order, active, icon, specSchema[]       (read: all, write: admin)
products/{productId}           name, brand, categoryId, description, active, featured, searchTokens[],
                               basePrice, oldPrice?, condition('new'|'secondHand'),
                               variants[{id, label, sku, priceDelta, stock}],
                               chips[], specs{}, images[{path,url}], accentHex, accent2Hex,
                               ratingAvg, ratingCount, createdAt, updatedAt         (read: all active, write: admin)
products/{pid}/reviews/{uid}   rating(1-5), title, body, createdAt, verifiedPurchase   (one review per user)
users/{uid}                    displayName, email, phone?, photoUrl?, createdAt, settings{}   (owner only)
users/{uid}/addresses/{id}     label, name, phone, line, district, province, postcode, isDefault
users/{uid}/cart/current       lines[{productId, variantId, qty}], couponCode?, updatedAt  (ids + qty only, never prices)
users/{uid}/wishlist/{pid}     addedAt
users/{uid}/recent/{pid}       viewedAt                                               (capped to ~20 client-side)
users/{uid}/purchases/{pid}    orderId, at                                            (written by Functions; enables verified reviews)
orders/{orderId}               uid, number('GM-100001'), items[snapshot], subtotal, discount, shipping, total,
                               status, payment{method,status,providerRef}, address(snapshot), express,
                               couponCode?, createdAt, updatedAt                      (read: owner/admin, write: Functions only)
orders/{oid}/events/{id}       status, note, at, by                                   (tracking timeline)
coupons/{code}                 type, value, minSubtotal, maxDiscount, startsAt, endsAt, usageLimit, usedCount, active
config/shipping                standardFee, expressFee, freeOver, etaDays            (read: all, write: admin)
counters/orders                next                                                   (Functions only)
```

Notes: reading the whole active catalogue (30 products today, hundreds later) with Firestore offline
persistence keeps search/filter instant and free of extra services. Move to Typesense/Algolia only when the
catalogue is large.

### 6.2 Storage

```
products/{productId}/{imageId}.webp      read: public · write/delete: admin only · image/* · ≤ 1.5 MB
users/{uid}/avatar.jpg (optional)        read/write: owner · image/* · ≤ 1 MB
```
Admin uploads are resized/compressed client-side before upload; Firestore stores `path` + `url`.
Existing bundled photos in `assets/images/` remain as a fallback.

### 6.3 Security model

* **Identity:** every visitor gets an anonymous Firebase user (cart/wishlist work for guests); sign-up links
  the anonymous account so data is kept. Placing orders requires a non-anonymous, **email-verified** account
  (Google accounts are verified).
* **Rules (deny by default):** public read of `categories`, active `products`, `config`; owner-only
  `users/{uid}/**` with field-shape validation; `orders` readable by owner/admin and **not writable by clients**;
  reviews: create/update only own doc, rating 1–5, length-limited, requires `users/{uid}/purchases/{pid}` to exist.
* **Admin:** custom claim `admin: true` set only by an Admin-SDK script run on your machine
  (`firebase/tools/set_admin.js`, service-account key never committed, added to `.gitignore`). Rules check
  `request.auth.token.admin == true`. UI hiding is cosmetic; the rules are the control.
* **Secrets:** nothing privileged in the app. Payment secret keys, webhook secrets and service accounts live
  only in Functions secrets (Secret Manager) or your local machine.
* **App Check** (Play Integrity / reCAPTCHA) enabled on Firestore, Storage, Functions; API keys restricted.
* **Abuse limits:** Functions validate input sizes; per-user order creation rate limit.

### 6.4 Server logic (Cloud Functions, TypeScript)

| Function | Purpose |
|---|---|
| `createOrder` (callable) | Reads cart + products + coupon + shipping config **server-side**, validates stock/active, computes totals, runs a transaction (decrement stock, increment order counter, write order + first event), clears cart, returns order id |
| `cancelOrder` (callable) | Allowed only while `processing`; restocks; refunds via gateway if paid |
| `validateCoupon` (callable) | Same logic as `createOrder`, for live preview in the cart |
| `onReviewWrite` (trigger) | Maintains `ratingAvg` / `ratingCount` |
| `onOrderStatusChange` (trigger) | Appends tracking event, grants `purchases/{pid}` when delivered |
| `paymentWebhook` (HTTPS) | Verifies provider signature, updates `payment.status` |
| admin callables | `setOrderStatus`, `adjustStock`, `upsertProduct` (validation), `setCouponActive` |

**Important decision:** Cloud Functions need the Firebase **Blaze (pay-as-you-go)** plan. As far as I know, new
projects also need Blaze for Cloud Storage, so you will need it anyway. Blaze keeps generous free monthly
quotas; set a budget alert. *(verify in your console)* Without Blaze the only alternative is client-side
transactions with weaker guarantees, which I do not recommend for real money.

### 6.5 Payment architecture

`PaymentGateway` interface in the app (`start(order) → PaymentAction`) with implementations selected by method:
* **Cash on delivery** — no gateway; order starts `awaiting_delivery_payment`.
* **PromptPay QR** — server creates a charge with the provider, app shows the QR, webhook confirms.
* **Cards** — provider-hosted/SDK card form so card numbers never touch your code or database.

Provider candidates for Thailand: Opn Payments (Omise), Stripe, 2C2P. Choice depends on your business
registration and fees, which I cannot verify; the architecture is the same for all of them.

---

## 7. Phased implementation plan

Your phase order is kept, but two things are interleaved because of dependencies: **per-user data can't be
secured before identity exists**, and **checkout needs server functions**. Milestones (M) map to your phases.

| Milestone | Your phase | Size |
|---|---|---|
| M0 Foundations | prerequisite | S |
| M1 Catalogue from Firestore + Storage reads | Phase 1 (part) | M |
| M2 Authentication hardening | Phase 2 | M |
| M3 Persistent user data | Phase 1 (part) | M |
| M4 Shopping features | Phase 3 | M |
| M5 Checkout, orders, payments | Phase 4 | L |
| M6 Admin | Phase 5 | L |
| M7 Production hardening | — | M |

### M0 — Foundations (prerequisites)
* Decide the open questions in §8. Create Firebase environments: `gadget-dev` (emulators) and `gadget-prod`.
* Rename the Android package / iOS bundle ID from `com.example.jm505_store` **before** registering release keys.
* Commit your generated `firebase_options.dart` + `google-services.json`; register debug SHA-1/256; set `minSdk 23`.
* Add `firebase/` folder: `firebase.json` emulators, empty deny-all `firestore.rules`/`storage.rules`.
* Add `core/` (`AppException`, `Loadable<T>`, Firebase error mapper); stricter `analysis_options.yaml`.
* Create repository interfaces + in-memory implementations replicating today's behaviour; split `AppState` into
  controllers behind `AppScope` with **no visual change**. Remove `_seed()` demo data.
* GitHub Actions: `flutter analyze` + `flutter test`.
* **Done when:** app looks and behaves as today, tests green, no sample data for real users.

### M1 — Catalogue from Firestore
* Entities + mappers; `FirestoreProductRepository`, `CategoryRepository` (data-driven categories).
* One-off seed script (`firebase/seed/`) loads the current 30 products from `data.dart` into Firestore.
* Catalogue controller: realtime snapshot of active products, offline cache, skeleton/loading/error/empty UI,
  pull-to-refresh. Home, catalogue, detail and cards read from it; `kProducts` removed from UI.
* Images: `images[]` URLs (Storage) with fallback to `assets/images` and to painted art.
* Rules v1: public read of catalogue, **no client writes**; emulator rule tests.
* **Done when:** the app shows Firestore products incl. offline, rules tests pass, no `data.dart` imports in UI.

### M2 — Authentication
* Anonymous sign-in on first launch; link to account on sign-up/sign-in (data preserved).
* Email/password registration with **verification** (banner, resend, "I've verified" refresh), password reset
  UI, Google sign-in (web popup, Android SHA keys), friendly errors (mostly present).
* `users/{uid}` profile created on first sign-in; edit name/phone/avatar (Storage).
* Protected operations: guard checkout, reviews, wishlist-sync-to-account messaging; session controller clears
  user state on sign-out.
* Rules v2: owner-only `users/**`. Rule tests: anonymous vs verified vs admin vs other user.
* **Done when:** a new user can register, verify, reset password, sign in with Google, and rules tests prove
  isolation.

### M3 — Persistent user data
* Cart (`users/{uid}/cart/current`, ids+qty only; prices re-read from catalogue), wishlist, addresses
  (default-address logic server-consistent), recently viewed (debounced writes), theme preference.
* Optimistic UI with rollback on failure; per-action error toasts; offline queue via Firestore persistence.
* Guest→account merge via anonymous-account linking.
* **Done when:** data survives restart and device change; no fake data; tests cover merge and default address.

### M4 — Shopping features
* Search: tokenised name/brand/spec search over the cached catalogue, debounced, recent searches.
* Filters: category, brand, price range, condition, in-stock, spec filters from `categories.specSchema`; sorting
  (price, newest, rating, discount). Filter state in URL query on web (if go_router is adopted in M7).
* Comparison: up to 4 products, sticky compare bar, side-by-side spec table (reuses `specs` map).
* Reviews: list, rating histogram, write/edit own review (verified-purchase badge), aggregates by Function.
* Recently viewed section wired to M3 storage.
* **Done when:** each feature has unit/widget tests; review rules tests pass.

### M5 — Checkout, orders, payment, tracking
* Cloud Functions project (`firebase/functions`, TypeScript, emulator tests).
* Cart totals preview via `validateCoupon`/`quote` callable; delivery calculation from `config/shipping`
  (standard/express, free-over threshold, province surcharge if wanted).
* `createOrder` transaction (stock, counter, snapshot, events). Idempotency key to prevent double submit.
* Order list/detail from Firestore with live status; cancel via function; "buy again".
* `PaymentGateway` abstraction + COD + PromptPay (provider per §8) + webhook; failure/retry UX.
* Notifications (email/LINE/FCM) **optional**, decide later.
* **Done when:** an order can't be created with tampered prices or insufficient stock (tested), payment status
  updates via webhook in the emulator, tracking updates live in the app.

### M6 — Admin
* Admin claim script; admin-only routes (`/admin`) shown only when token has `admin`.
* Products: create/edit/delete (soft-delete via `active=false`), variants/SKUs, specs, chips, featured flag.
* Images: pick → compress → upload to Storage → reorder/delete; progress and error handling.
* Inventory: stock per variant, low-stock list, adjustment log.
* Orders: filter by status, update status (writes tracking events), cancel/refund.
* Categories and coupons management; audit log collection for admin writes.
* Rules v3 + tests: non-admin can't write anything admin-only, including Storage.
* **Done when:** all admin writes pass through validated Functions or admin-only rules, with tests.

### M7 — Production hardening
* App Check, API key restrictions, budget alerts, Crashlytics/Performance (optional), Firestore indexes and
  backups/export schedule.
* Accessibility (`Semantics`, contrast, text scaling), Thai/English localisation, SEO/deep links decision
  (`go_router`) for web, privacy policy / terms (consult a lawyer for PDPA obligations).
* Release: Play signing keys (SHA registered), versioning, staged rollout, Vercel env for web.

---

## 8. Decisions I need from you (with my recommendation)

| # | Decision | Recommendation |
|---|---|---|
| 1 | Use Firebase **Blaze** plan (needed for Functions, likely Storage)? | Yes, with a low budget alert |
| 2 | Firestore region | `asia-southeast1` (Singapore); permanent |
| 3 | Payment provider and methods at launch | COD + PromptPay first; cards later |
| 4 | Guests: browse + cart as anonymous users, **verified account required to order**? | Yes |
| 5 | Admin UI inside this app (web, role-gated) or a separate admin site? | Inside this app, web-first |
| 6 | New Android package / iOS bundle ID | e.g. `com.<yourbrand>.gadgetmobile` (permanent once published) |
| 7 | Languages at launch | English + Thai |
| 8 | Delivery rules (flat fee, free-over amount, express price, areas) | Config doc so you can change without a release |
| 9 | Returns/refund policy shown in app ("7-day return" text exists) | Confirm real policy |

---

## 9. Testing strategy (every milestone ships with tests)

* **Unit:** pricing/delivery/coupon logic, mappers, controllers with fake repositories.
* **Repository:** `fake_cloud_firestore` (dev dependency) for mapping and query behaviour.
* **Security rules:** Firebase emulator + `@firebase/rules-unit-testing` in `firebase/tests/` — anonymous, verified
  user, other user, admin, unauthenticated.
* **Functions:** emulator integration tests (tampered price, stock race, coupon limits, webhook signature).
* **Widget:** cart, checkout, auth forms with fakes; golden tests for the home card and detail page are optional.
* **CI:** analyze + test + rules tests on every push.
* I cannot run Flutter in my environment, so each increment is kept small and I will run static checks; you run
  `flutter analyze` / `flutter test` and paste errors, as we have been doing.

---

## 10. Dependencies

| Add | Milestone | Why |
|---|---|---|
| `cloud_firestore` | M1 | database |
| `firebase_storage` | M1/M2 | images |
| `firebase_app_check` | M7 | abuse protection |
| `cloud_functions` | M5 | callable server logic |
| `image_picker` | M2/M6 | avatar and admin uploads |
| `fake_cloud_firestore` (dev) | M1 | repository tests |
| `go_router` | M7, only if web deep links are wanted | URLs per product |
| provider SDK / WebView | M5 | depends on §8 #3 |

Not adding: Riverpod/Bloc/get_it, local-database packages, UI kits.

---

## 11. Proposed first increments (small, reviewable)

1. **M0-a** package rename + commit Firebase files + SHA keys + `minSdk 23` (config only).
2. **M0-b** `core/` + repository interfaces + in-memory implementations + `_seed()` removal, no UI change.
3. **M0-c** split `AppState` into controllers; CI.
4. **M1-a** Firestore rules v1 + emulator tests; seed script.
5. **M1-b** Firestore `ProductRepository` + catalogue controller + loading/error states.

Each increment ends with something you can run and check before the next starts.
