# Bookstore — Flutter × Firebase

Production-ready e-book store for Android & iOS: clean architecture, Riverpod
state management, Firebase Auth + Firestore + Storage, and a Stripe checkout
with an offline-safe mock fallback.

## Stack

| Layer        | Tech                                                  |
|--------------|-------------------------------------------------------|
| UI           | Flutter 3.x (Material 3, light/dark themes)           |
| State        | flutter_riverpod (Notifier/StreamProvider)            |
| Navigation   | go_router (auth-aware redirects)                      |
| Auth         | Firebase Auth (email/password + Google Sign-In)       |
| Data         | Cloud Firestore (FirestoreService, typed models)      |
| Media        | Firebase Storage (Book covers, EPUBs, avatars)        |
| Payments     | Stripe PaymentSheet + Cloud Functions (mock fallback) |
| Catalog seed | Callable Cloud Function (`seedCatalog`)               |

## Project layout

```
lib/
├── main.dart            # Firebase init, provider overrides
├── app.dart             # BookstoreApp (MaterialApp.router)
├── config/              # constants, theme, router (AppRoutes)
├── models/              # Book, AppUser, CartItem/Cart, Order, Result
├── services/            # AuthService, FirestoreService, StorageService, PaymentService
├── providers/           # app/catalog/cart/order/settings providers
├── screens/             # auth · home · detail · search · cart · library · profile
├── widgets/             # BookCover, BookCard, state widgets, RatingStars
└── utils/               # validators, currency/date formatting
functions/               # Cloud Functions (Stripe, orders, seed)
firestore.rules          # SECURE rules (server-authoritative orders)
firestore.rules.mock     # DEV rules for mock payment mode (never ship)
scripts/                 # deploy-mock-rules.ps1 / deploy-secure-rules.ps1
```

## 1. One-time Firebase setup (Console)

1. Create a project at <https://console.firebase.google.com>.
2. **Authentication → Sign-in method**: enable *Email/Password* and
   *Google*.
3. **Firestore Database**: create in production mode, region closest to you.
4. **Storage**: create in production mode.
5. **Add app → Android**: package name `com.bookstore.bookstore_app`.
   Register the debug signing certificates (from your machine):

   ```
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
   ```

   Your debug SHA-1 and SHA-256 (generated for this project):

   ```
   SHA1:   AC:2F:9B:40:BC:E1:2C:DF:27:73:3B:AF:05:8F:2E:FD:3D:D9:78:9D
   SHA256: 27:CA:B1:D5:22:F5:6F:D9:B6:34:79:BB:B0:E5:03:65:95:AD:A4:A8:34:78:B4:DB:FC:DB:E9:C7:70:DF:D5:1F
   ```

   Download `google-services.json` → **replace**
   `android/app/google-services.json` (the file in the repo is a build-only
   placeholder).
6. **Add app → iOS** (bundle id `com.bookstore.bookstoreApp`): download
   `GoogleService-Info.plist` → place it at `ios/Runner/GoogleService-Info.plist`.
   Open the plist and replace the placeholder URL scheme in
   `ios/Runner/Info.plist` (`com.googleusercontent.apps.REPLACE_ME`) with the
   `REVERSED_CLIENT_ID` from the downloaded plist.
7. Save `firebase.json` paths as-is; deploy rules:

   ```bash
   npm i -g firebase-tools
   firebase login
   firebase deploy --only firestore:rules,storage:rules
   ```

   > Emulator note: with `useMockPayments = true` the *client* writes orders
   > + library entries (dev convenience). Match that with the DEV rules:
   > `powershell -File scripts/deploy-mock-rules.ps1` then
   > `firebase deploy --only firestore:rules`. When the Cloud Functions are
   > deployed and checkout moves server-authoritative, restore the secure
   > rules with `scripts/deploy-secure-rules.ps1`. **Never ship mock rules to
   > a production, real-money project.**

## 2. Cloud Functions

```bash
cd functions
npm install
firebase functions:config:set stripe.secret_key="sk_live_..."   # or sk_test_
firebase functions:secrets:set STRIPE_SECRET_KEY
firebase functions:secrets:set STRIPE_WEBHOOK_SECRET
npm run deploy
```

Deployed callables:

- `seedCatalog` (admin-only, idempotent) — seeds ~16 books. Call it once from
  the console to populate the catalog:
  `firebase functions:call seedCatalog` (after `firebase use` your project).
  Add `"admin": true` to your own test user's Auth custom claims first
  (`firebase.auth().setCustomUserClaims('uid', {admin: true})`).
- `createPaymentIntent` — server-verified PaymentIntent creation.
- `stripeWebhook` — settles orders + provisions libraries (register the
  endpoint in the Stripe dashboard: `https://<region>-<project>.cloudfunctions.net/stripeWebhook`).
- `createOrder` — trust boundary for order creation (used by mock mode).

## 3. Run the app

```bash
flutter pub get
flutter run        # Android device/emulator
```

Tests & static analysis:

```bash
flutter analyze
flutter test
```

Verified build: `flutter build apk --debug` ✔ (analyzer clean, 13/13 tests
passing on this machine).

## 4. Payments: mock vs Stripe

`AppConfig.useMockPayments = true` by default:

- Checkout charges instantly with the "Demo payment" method — the whole UI
  flow works without any Stripe keys.
- Set `useMockPayments = false`, set `stripePublishableKey` (pk_live_) and
  deploy the functions + webhook to go live. In Stripe mode the PaymentSheet
  flow is used and the **webhook** settles the order — do not ship mock rules.
- Stripe amounts are computed server-side from the user's cart document; the
  client never supplies totals, so totals cannot be forged.

## 5. Architecture notes

- **Result<T>** seals all service return values; UI code pattern-matches
  `Success`/`Failure` — no raw exceptions cross service boundaries.
- **Cart**: in-memory while signed out, promoted to `carts/{uid}` on first
  sign-in, then synced live.
- **Library**: `users/{uid}/library/{bookId}` — read by the app, written only
  by Cloud Functions (or dev rules in mock mode).
- **Reader**: bundled paginated reader (font size, fullscreen). Swap the page
  content with an EPUB renderer once real files live in Storage under
  `books/epubs/` (the `epubUrl` field is already wired).
- Firestore indexes live in `firestore.indexes.json` and are deployed with
  the Firestore rules command; the bootstrapped catalog needs no additional
  composite indexes for the shipped queries.

## Troubleshooting

- `google-services.json is missing` → you ran without the placeholder or the
  file was deleted; restore from the Firebase console.
- `CXX1101 / NDK` errors → delete `%LOCALAPPDATA%\Android\sdk\ndk\*` and
  rebuild; Gradle re-downloads it.
- Google Sign-In fails on iOS → confirm the `CFBundleURLTypes` scheme matches
  the `REVERSED_CLIENT_ID` in your `GoogleService-Info.plist`.
- Google Sign-In fails on Android → the SHA-1 registered in the console must
  match the keystore that signs the APK (see section 1 for the debug cert).