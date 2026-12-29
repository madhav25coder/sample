# WarrantyWallet

**Every warranty. One wallet.**

WarrantyWallet is a complete, offline-first Flutter Android app for storing product
warranties, scanning purchase receipts, tracking expiry dates, keeping service-centre
contacts and generating warranty claim requests.

Everything lives on the phone in a private SQLite database — **no Firebase, no account
server, no API keys and no sign-up on the internet are needed.**

| Item | Location |
| --- | --- |
| Ready-to-install release APK | [GitHub Releases — v1.0.0](https://github.com/madhav25coder/sample/releases/tag/v1.0.0) (asset `WarrantyWallet-v1.0.0-release.apk`) |
| Fresh build output | `build/app/outputs/flutter-apk/app-release.apk` |
| Flutter source | `lib/` |
| Tests | `test/` |
| Manual test plan | `docs/TEST_PLAN.md` |

---

## 1. What the app does

### Accounts (fully offline)
- **Register** with full name, email, phone number and password. Validation is built in.
- **Sign in** with email and password. The session is remembered until you sign out.
- **Forgot password?** Recover the local account by confirming the registered
  **email + phone number pair**, then set a new password.
- **Password security:** passwords are never stored as plain text. Each password is
  hashed with **PBKDF2-HMAC-SHA256** (10,000 iterations, 32-byte key) using a random
  16-byte salt per user.
- **Profile:** edit name and phone; change password; sign out.

### Warranties
- **Add a warranty** with product name, brand, category, purchase date, purchase price,
  warranty duration (months/years), auto-calculated expiry date, store name, optional
  serial/IMEI, notes and an optional receipt photo.
- **List, search, filter, edit and delete** warranties.
  - Search matches product, brand, store, category, serial number and notes.
  - Filters: **All**, **Active**, **Expiring soon**, **Expired**.
- **Warranty details** shows a progress timeline, full purchase details, the receipt
  viewer, the reminder schedule and related claims.
- **Status rules** (today is compared with the expiry date only):

  | Status | Days remaining until expiry |
  | --- | --- |
  | Active | more than 30 days |
  | Expiring soon | 0 to 30 days (0 = expires today) |
  | Expired | less than 0 (yesterday or earlier) |

  The three groups are disjoint, so **Total = Active + Expiring soon + Expired**.
- **Dashboard (Home)** shows totals for all four figures, protected purchase value
  (products not yet expired), quick actions, expiring-soon items and recently added
  warranties.
- **Automatic expiry calculation** adds calendar months and clamps end-of-month dates
  (for example, 31 January + 1 month = 28 February, or 29 February in a leap year).

### Receipt Scanner (camera / gallery + OCR)
1. Open the **Scan** tab and choose **Take Photo** or **Choose from Gallery**.
2. The image is copied into the app's private `receipts` folder so it stays available
   even if the gallery image is deleted later.
3. **Google ML Kit Text Recognition** (on-device, Latin script) reads the receipt text.
4. A heuristic parser extracts the product name, brand, purchase date, price, warranty
   period and store name.
5. The **Review Receipt** form opens pre-filled. OCR is a best-effort suggestion — check
   and edit every field before tapping **Confirm & Save Warranty**.
6. The scanned text can be expanded on the review screen for reference.
7. If OCR finds nothing or fails, the same form still opens for manual entry with a
   clear notice. If you leave without saving, the temporary receipt image is removed.
8. Saved receipts can be viewed full-screen with pinch-to-zoom from the warranty
   details screen.

### Expiry reminders (local notifications)
- Three reminders are scheduled per warranty, each at **9:00 AM local time**:
  - 30 days before expiry
  - 7 days before expiry
  - on the expiry date
- Reminder dates that fall **before the purchase date** or **in the past** are skipped
  automatically.
- Reminders are **on by default**. On the first warranty save, Android 13+ asks for
  notification permission. If you deny it, the app switches reminders off and the
  Notifications screen explains how to re-enable them.
- Android may deliver these notifications a little later than 9:00 AM because the app
  uses **inexact** alarms — this avoids the restricted "exact alarm" permission and is
  friendlier to battery life.
- Reminders are re-scheduled after the phone restarts or the app updates.
- The **Notifications** screen has a master switch, a description of the schedule, and
  lists of expiring-soon and expired warranties.

### Service Centres
- Save brand-authorised service centres or helplines with name, brand, phone, email,
  city, address and notes.
- Search saved contacts.
- Tap **Call** to open the dialer with the number filled in, or **Email** to open your
  email app with a pre-filled subject.
- Edit or delete contacts at any time.

### Warranty Claim Generator
- Pick a saved product, describe the issue (with one-tap suggestion chips such as
  "Not switching on" or "Display / screen problem"), and optionally choose a saved
  service centre.
- A **live draft preview** updates as you type.
- Tap **Generate Claim Request** to save the claim to history with a unique reference
  like `WW-20261223-4821`.
- Send the generated claim using:
  - **Share** — Android share sheet for any app
  - **Email** — opens your email app with subject and body; addressed to the selected
    centre if it has an email
  - **WhatsApp** — opens a chat with the text ready to send (uses the centre's
    10-digit number when available)
  - **Copy text** — copies the complete claim to the clipboard
- Claims start with status **Generated** and move to **Shared** once you share, email,
  WhatsApp or copy them.
- **Claim History** lists every claim; open one to read, share, copy or delete it.

### Design
- Modern Material 3 blue-and-white theme: primary `#1565C0`, background `#F4F7FB`,
  white rounded cards, soft shadows, status colour chips and a custom bottom bar with
  a raised **Scan** button.
- Branded splash screen, custom launcher icon (gradient + shield + check) and Android
  adaptive / themed icons.
- Currency is shown in Indian Rupees (`₹`) with `en_IN` digit grouping (for example
  `₹1,23,456.50`).
- Works fully offline. The app's own code makes no network calls. The Android build
  requests `INTERNET` and `ACCESS_NETWORK_STATE` only because Google ML Kit's bundled
  `datatransport` library adds them during manifest merging (for optional telemetry);
  the app has no server, no Firebase and never sends your data anywhere. You can block
  the app's network access in Android settings and everything still works.

---

## 2. Screens

### The 12 required screens

| # | Screen | Where to find it | File |
| --- | --- | --- | --- |
| 1 | Splash | Opens the app; initialises storage then routes to Login or Home | `lib/screens/splash/splash_screen.dart` |
| 2 | Login | Email + password sign in | `lib/screens/auth/login_screen.dart` |
| 3 | Register | Create a local account | `lib/screens/auth/register_screen.dart` |
| 4 | Dashboard | Home tab: totals, protected value, quick actions, expiring soon, recent items | `lib/screens/home/home_screen.dart` |
| 5 | Add Warranty | Add form, also reused for Edit and receipt review | `lib/screens/warranties/add_warranty_screen.dart` |
| 6 | Receipt Scanner | Center **Scan** tab | `lib/screens/scanner/receipt_scanner_screen.dart` |
| 7 | Warranty List | **Warranties** tab: search + status filters | `lib/screens/warranties/warranty_list_screen.dart` |
| 8 | Warranty Details | Tap any warranty card | `lib/screens/warranties/warranty_details_screen.dart` |
| 9 | Notifications | Reminder switch + expiring/expired lists | `lib/screens/notifications/notifications_screen.dart` |
| 10 | Service Centre | **Service** tab: saved contacts with call/email | `lib/screens/service_centre/service_centre_screen.dart` |
| 11 | Claim Generator | From a warranty or Home quick action | `lib/screens/claims/claim_generator_screen.dart` |
| 12 | User Profile | **Profile** tab | `lib/screens/profile/profile_screen.dart` |

### Supporting screens

| Screen | Purpose | File |
| --- | --- | --- |
| Forgot Password | Offline recovery with registered email + phone | `lib/screens/auth/forgot_password_screen.dart` |
| Receipt Viewer | Full-screen zoomable receipt image | `lib/screens/warranties/receipt_viewer_screen.dart` |
| Service Centre Form | Add / edit a contact | `lib/screens/service_centre/service_centre_form_screen.dart` |
| Claim History | All saved claims with detail, share, copy and delete | `lib/screens/claims/claim_history_screen.dart` |
| Edit Profile | Update name and phone | `lib/screens/profile/edit_profile_screen.dart` |
| Change Password | Verify the current password and set a new one | `lib/screens/profile/change_password_screen.dart` |

**Bottom navigation:** Home, Warranties, **Scan** (raised center button), Service,
Profile. Pressing Android Back on a non-Home tab returns to Home.

---

## 3. Technology stack and why SQLite (no Firebase)

| Layer | Choice | Reason |
| --- | --- | --- |
| UI | Flutter 3.50.4 / Dart 3.14.4, Material 3 via `material_ui` | Single codebase, polished Android UI |
| State | `provider` (`ChangeNotifier`) | Simple, beginner-friendly single source of truth |
| Database | **SQLite** through `sqflite` | Fully offline, structured relational data, no server or account setup |
| Session / preferences | `shared_preferences` | Remembers the signed-in user and reminder preferences |
| Auth | Custom local auth with `crypto` (PBKDF2-HMAC-SHA256) | No internet, no Firebase Auth project needed |
| OCR | `google_mlkit_text_recognition` | On-device receipt text recognition, no API key |
| Images | `image_picker`, `path_provider` | Camera / gallery capture and private receipt storage |
| Notifications | `flutter_local_notifications` + `timezone` + `flutter_timezone` | Local scheduled reminders without a push server |
| Sharing | `share_plus`, `url_launcher` | Share sheet, email, WhatsApp, dialer and email for service centres |
| Formatting | `intl` (`en_IN`) | ₹ formatting and dd MMM yyyy dates |

### Why not Firebase?

Firebase would require creating a Firebase project, adding `google-services.json`,
enabling billing/services and an internet connection for sign-in and Firestore. The
brief asks for a working offline app that a beginner can build immediately, so
WarrantyWallet uses **SQLite on the device** for accounts, warranties, service centres
and claims. **No Firebase configuration is required and no `google-services.json`
file is used.** The app even works in airplane mode.

> If you later want cloud sync, the repository layer (`lib/data/repositories/`) is the
> only part that needs a new implementation — the screens and models stay the same.

---

## 4. Dependencies

All dependencies are declared in `pubspec.yaml` and pinned by `pubspec.lock`.

### Runtime

| Package | Version | Used for |
| --- | --- | --- |
| `material_ui` | ^1.1.0 | Material 3 widgets for Flutter 3.50+ (replaces the deprecated `flutter/material.dart` import) |
| `cupertino_icons` | ^1.0.8 | Cupertino icon font (comes from the Flutter template) |
| `provider` | ^6.1.6 | App-wide state (`AppState`) |
| `sqflite` | ^2.4.8 | SQLite database on Android |
| `path` | ^1.9.1 | Joining database and receipt file paths |
| `path_provider` | ^2.1.7 | Private app documents directory for receipts |
| `shared_preferences` | ^2.5.6 | Session user id and reminder settings |
| `crypto` | ^3.0.8 | PBKDF2-HMAC-SHA256 password hashing |
| `image_picker` | ^1.2.4 | Camera and gallery receipt capture |
| `google_mlkit_text_recognition` | ^1.0.3 | On-device OCR (Latin script) |
| `flutter_local_notifications` | ^23.2.0 | Local expiry reminders |
| `timezone` | ^0.11.2 | Local-time scheduling at 9:00 AM |
| `flutter_timezone` | ^5.1.1 | Detects the phone's time zone |
| `url_launcher` | ^6.3.3 | `tel:`, `mailto:` and `https://wa.me/` links |
| `share_plus` | ^13.3.1 | Android share sheet for claims |
| `intl` | ^0.20.3 | `₹` currency and date formatting |

### Development / testing

| Package | Version | Used for |
| --- | --- | --- |
| `flutter_test` | SDK | Widget and unit tests |
| `flutter_lints` | ^6.0.0 | Recommended Dart lints |
| `sqflite_common_ffi` | ^2.4.8 | In-memory SQLite for repository and state tests on the computer |
| `flutter_launcher_icons` | ^0.14.4 | Generates Android launcher icons from `assets/icon/` |

---

## 5. Project structure

```
WarrantyWallet/
├── README.md                           <- this file
├── docs/
│   └── TEST_PLAN.md                    <- manual test cases and QA checklist
├── pubspec.yaml / pubspec.lock
├── analysis_options.yaml
├── assets/
│   └── icon/                           <- source artwork for launcher icons
├── tool/
│   └── generate_icons.py               <- regenerates assets/icon/*.png (Pillow)
├── android/
│   ├── key.properties                  <- local signing config (ignored by Git; create your own)
│   ├── app/
│   │   ├── build.gradle.kts            <- compileSdk 37, desugaring, signing
│   │   ├── proguard-rules.pro          <- R8 keep rules for ML Kit OCR
│   │   ├── upload-keystore.jks         <- local demo keystore (ignored by Git; create your own)
│   │   └── src/main/
│   │       ├── AndroidManifest.xml     <- permissions, notification receivers, queries
│   │       └── res/                    <- icons, adaptive icon, notification icon, splash
│   └── gradle.properties
├── lib/
│   ├── main.dart                       <- entry point
│   ├── app.dart                        <- MaterialApp + Provider + theme
│   ├── core/
│   │   ├── constants/app_constants.dart
│   │   ├── theme/app_theme.dart        <- colours, typography, Material 3 theme
│   │   ├── utils/date_helper.dart      <- AppDates + Formatters
│   │   ├── utils/validators.dart       <- form validation
│   │   ├── utils/launch_utils.dart     <- external links + receipt image widget
│   │   └── widgets/                    <- buttons, cards, badges, empty states, logo…
│   ├── models/                         <- UserProfile, Warranty, ServiceCentre, WarrantyClaim, ParsedReceipt
│   ├── data/
│   │   ├── database/app_database.dart  <- SQLite schema and creation
│   │   └── repositories/               <- auth, warranty, service centre, claim CRUD
│   ├── services/
│   │   ├── ocr_service.dart            <- ML Kit wrapper
│   │   ├── receipt_parser.dart         <- receipt text → suggested fields
│   │   ├── receipt_storage.dart        <- copies receipts into app storage
│   │   ├── claim_builder.dart          <- claim reference, subject and letter text
│   │   └── notification_service.dart   <- schedules/cancels expiry reminders
│   ├── state/app_state.dart            <- ChangeNotifier used by every screen
│   └── screens/
│       ├── splash/  auth/  home/  warranties/  scanner/
│       ├── notifications/  service_centre/  claims/  profile/  navigation/
└── test/
    ├── date_helper_test.dart           <- dates, formatters, validators
    ├── receipt_parser_test.dart        <- OCR text parsing
    ├── warranty_test.dart              <- status rules, claim builder, reminder schedule
    ├── database_repository_test.dart   <- auth + CRUD against in-memory SQLite
    ├── app_state_test.dart             <- end-to-end state flows
    └── widget_test.dart                <- splash → login widget test
```

---

## 6. Database design

The database file is `warranty_wallet.db`, created automatically on first launch in the
app's private database directory. Foreign keys are enabled (`PRAGMA foreign_keys = ON`)
and every child table cascades on delete. Dates that represent a calendar day are
stored as `yyyy-MM-dd` text; timestamps are stored as UTC ISO-8601 text.

```
users (1) ────< warranties (1) ────< claims
   │
   └──────────< service_centres
```

### Table `users`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | INTEGER PK AUTOINCREMENT | |
| `full_name` | TEXT NOT NULL | |
| `email` | TEXT NOT NULL UNIQUE | Always stored lower-case; used as the sign-in id |
| `phone` | TEXT NOT NULL | Used for offline password recovery |
| `password_hash` | TEXT NOT NULL | Base64 PBKDF2-HMAC-SHA256 hash |
| `password_salt` | TEXT NOT NULL | Random 16-byte Base64 salt |
| `created_at`, `updated_at` | TEXT NOT NULL | UTC ISO-8601 |

### Table `warranties`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | INTEGER PK AUTOINCREMENT | |
| `user_id` | INTEGER NOT NULL | → `users.id` ON DELETE CASCADE |
| `product_name` | TEXT NOT NULL | |
| `brand` | TEXT NOT NULL | |
| `category` | TEXT NOT NULL | One of the categories in `AppConstants.categories` |
| `purchase_date` | TEXT NOT NULL | `yyyy-MM-dd` |
| `purchase_price` | REAL NOT NULL | In INR |
| `warranty_months` | INTEGER NOT NULL | Total duration in months |
| `expiry_date` | TEXT NOT NULL | `yyyy-MM-dd`, computed as purchase date + months |
| `store_name` | TEXT NOT NULL DEFAULT '' | |
| `serial_number` | TEXT NOT NULL DEFAULT '' | Serial / IMEI |
| `notes` | TEXT NOT NULL DEFAULT '' | |
| `receipt_path` | TEXT NULL | File **name** inside the private `receipts` folder |
| `created_at`, `updated_at` | TEXT NOT NULL | UTC ISO-8601 |

Indexes: `idx_warranties_user (user_id)`,
`idx_warranties_expiry (user_id, expiry_date)`.

### Table `service_centres`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | INTEGER PK AUTOINCREMENT | |
| `user_id` | INTEGER NOT NULL | → `users.id` ON DELETE CASCADE |
| `name` | TEXT NOT NULL | |
| `brand` | TEXT NOT NULL DEFAULT '' | Blank means multi-brand |
| `phone`, `email`, `address`, `city`, `notes` | TEXT NOT NULL DEFAULT '' | |
| `created_at`, `updated_at` | TEXT NOT NULL | UTC ISO-8601 |

Index: `idx_service_centres_user (user_id)`.

### Table `claims`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | INTEGER PK AUTOINCREMENT | |
| `user_id` | INTEGER NOT NULL | → `users.id` ON DELETE CASCADE |
| `warranty_id` | INTEGER NOT NULL | → `warranties.id` ON DELETE CASCADE |
| `claim_number` | TEXT NOT NULL | e.g. `WW-20261223-4821` |
| `issue_description` | TEXT NOT NULL | |
| `generated_text` | TEXT NOT NULL | Full claim letter shown/shared |
| `status` | TEXT NOT NULL DEFAULT 'Generated' | `Generated` or `Shared` |
| `created_at`, `updated_at` | TEXT NOT NULL | UTC ISO-8601 |

Indexes: `idx_claims_user (user_id)`, `idx_claims_warranty (warranty_id)`.

### Status and totals are calculated, not stored

A warranty's status is derived from its expiry date whenever it is displayed, so it
always stays correct without background jobs. The dashboard counts come from
`AppState.activeCount`, `expiringSoonCount` and `expiredCount`.

---

## 7. How the main flows work

### App start
`main.dart` creates one `AppState` (database, notifications, receipt storage) and
passes it to `WarrantyWalletApp`. The splash screen calls `AppState.initialize()`:
opens SQLite, loads preferences, prepares the receipts folder, initialises
notifications, and restores the saved session if one exists. After a short branded
delay it replaces itself with either the **Login** screen or the **MainShell**
dashboard.

### Sign in / register / recovery
- `AuthRepository` normalises emails to lower case and checks duplicates.
- Register and login run inside `AppState`, which then loads that user's warranties,
  service centres and claims and syncs reminders.
- Recovery verifies that the entered phone digits match the phone saved for that
  email, then stores a newly salted password hash.

### Scanning a receipt
```
image_picker  →  ReceiptStorage.importImage()  →  OcrService.recognizeText()
      →  ReceiptParser.parse()  →  AddWarrantyScreen(prefill, OCR info banner)
      →  user reviews/edits  →  AppState.addWarranty()  →  reminders scheduled
```
- `ReceiptParser` looks for known brands, product keywords, invoice dates
  (`15/01/2026`, `03-Feb-2026`, `15 Jan 2026`, …), totals (`Grand Total`, `Total
  Amount`, `₹ …`) and warranty phrases (`1 year warranty`, `Warranty: 12 months`).
- Every parsed value is optional and editable; the raw text is kept only for the
  review screen.
- The pending receipt file is owned by the form until the warranty is saved, and is
  deleted if the user abandons the form.

### Expiry reminders
- `NotificationService` schedules three notifications per warranty:
  `id = warrantyId * 10 + slot`, where slot `0` = 30 days before, `1` = 7 days before
  and `2` = expiry day.
- `AndroidScheduleMode.inexactAllowWhileIdle` is used — no exact-alarm permission.
- `NotificationService.reminderScheduleFor()` is a pure function shared by the UI and
  tests so the reminder plan on screen matches what is scheduled.
- On first save, Android 13+ permission (`POST_NOTIFICATIONS`) is requested. If denied,
  reminders are turned off in preferences. The Notifications screen can ask again.

### Claim generation
`ClaimBuilder.build()` creates a structured letter containing the reference number,
date, optional addressee (service centre), product details, purchase and warranty
details, issue description and customer contact details. `ClaimBuilder.newReference()`
produces `WW-yyyyMMdd-NNNN`. Sharing opens Android intents; the claim is saved first
with status `Generated`, then updated to `Shared` when an action completes.

### External links
- Phone: `tel:` URI built by `Formatters.dialablePhone` (keeps digits and a leading
  `+`).
- Email: `mailto:` URI with subject/body.
- WhatsApp: `https://wa.me/<number>?text=<claim>`; falls back to `wa.me/?text=...`
  when no 10-digit Indian number is available.

---

## 8. Getting started (beginner-friendly)

The project was created and built with the following tools. Newer Flutter versions
may also work, but these are the exact versions used and tested.

| Tool | Version used |
| --- | --- |
| Flutter (stable) | **3.50.4** |
| Dart | **3.14.4** (comes with Flutter) |
| Java | **JDK 17** (Eclipse Temurin 17.0.21.1) |
| Android SDK Platform | **Android 17 / API 37.0** (`platforms;android-37.0`) |
| Android SDK Build-Tools | **37.0.0** |
| Android SDK Platform-Tools | 37.0.3 |
| Android NDK (Side by side) | **28.2.13676358** (r28c) |
| Android SDK Command-line Tools | 24.0.0 (`cmdline-tools;latest`) |
| Gradle / Android Gradle Plugin / Kotlin | 9.5.0 / 9.3.1 / 2.4.20 (all included in the project) |

> **Why API 37?** `flutter_local_notifications` 23.x requires `compileSdk = 37`.
> The app still supports Android 7.0+ (`minSdk = 24`) and targets API 36
> (`targetSdk = 36`).

### Step 1 — Install the tools

1. **Flutter SDK**: follow <https://docs.flutter.dev/get-started/install/windows>.
   On this computer Flutter is at `C:\dev\flutter`.
2. **JDK 17**: install Eclipse Temurin 17 (for example
   <https://adoptium.net/temurin/releases/?version=17>). On this computer it is at
   `C:\dev\jdk17`.
3. **Android Studio** (easiest way to get the Android SDK): install it, then open
   **More Actions → SDK Manager** and under **SDK Platforms** install
   **Android 17 (API 37)** (it installs the folder `platforms/android-37.0`), and under
   **SDK Tools** install **Android SDK Build-Tools 37**, **Android SDK Platform-Tools**,
   **NDK (Side by side) 28.2.13676358** and **Android SDK Command-line Tools (latest)**.
   Alternatively, from a terminal with the tools on `Path`:

   ```powershell
   android sdk install "ndk/28.2.13676358"
   ```

   The NDK is required by Flutter 3.50's Android build even though this app has no
   custom C/C++ code.
4. Accept Android licences once:

   ```powershell
   flutter doctor --android-licenses
   ```

### Step 2 — Set environment variables (Windows PowerShell)

These are the variables used on this computer; change the paths if you installed the
tools elsewhere:

```powershell
$env:JAVA_HOME = 'C:\dev\jdk17'
$env:ANDROID_HOME = 'C:\Android\Sdk'
$env:ANDROID_SDK_ROOT = 'C:\Android\Sdk'
$env:Path = "C:\dev\flutter\bin;C:\dev\jdk17\bin;C:\Android\Sdk\cmdline-tools\latest\bin;C:\Android\Sdk\platform-tools;$env:Path"
```

To make them permanent, add `JAVA_HOME`, `ANDROID_HOME` and the `Path` entries in
**System Properties → Environment Variables**, then reopen the terminal.

Verify everything:

```powershell
flutter doctor -v
```

You should see green ticks for **Flutter**, **Android toolchain** and **Android
Studio**. (A missing Visual Studio C++ toolchain is fine — it is only needed for
Windows desktop apps.)

### Step 3 — Open the project and fetch packages

```powershell
cd "C:\Users\Madhan\Documents\Default Project\WarrantyWallet"
flutter pub get
flutter analyze
```

`flutter pub get` downloads the Dart packages listed in `pubspec.yaml`.
`flutter analyze` should finish with **No issues found!**.

### Step 4 — Run the app

- **On a real Android phone:** enable *Developer options → USB debugging*, connect it
  with a USB cable, accept the debugging prompt, then run:

  ```powershell
  flutter devices
  flutter run
  ```

- **On an emulator:** create a virtual device in Android Studio's **Device Manager**
  (API 36 or 37 recommended) and start it, then run `flutter run`.

The first Android build downloads Gradle and the Android dependencies, so it can take
several minutes. Later builds are much faster.

> If `android/local.properties` points to old SDK paths on a different computer, delete
> that file (it is machine-specific and regenerated automatically) and run
> `flutter pub get` again with `ANDROID_HOME` set.

---

## 9. Building the release APK and AAB

### Release APK

```powershell
cd "C:\Users\Madhan\Documents\Default Project\WarrantyWallet"
flutter build apk --release
```

Outputs:

- `build/app/outputs/flutter-apk/app-release.apk` — the release APK
- `build/app/outputs/flutter-apk/app-release.apk.sha1` — checksum file

The tested release APK is attached to the
[GitHub v1.0.0 Release](https://github.com/madhav25coder/sample/releases/tag/v1.0.0)
(it is kept out of Git history because it is 83.5 MB). After downloading or building,
the file is named `WarrantyWallet-v1.0.0-release.apk` if you copy it to the project
root, or use `build\app\outputs\flutter-apk\app-release.apk` directly:

Install it on a connected phone:

```powershell
adb install -r .\WarrantyWallet-v1.0.0-release.apk
```

or copy the APK to the phone and open it (allow "Install unknown apps" for the file
manager if Android asks).

### Android App Bundle (for Google Play later)

```powershell
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`.

### Signing — important

Release builds are signed using `android/key.properties` and the keystore it points
to. For security, **keystores and `key.properties` are never committed to Git** (they
are ignored by `android/.gitignore`).

The ready-made `WarrantyWallet-v1.0.0-release.apk` attached to the GitHub Release was
signed with a demo keystore (`CN=WarrantyWallet Demo`) created while building it. That
demo keystore is not in the repository. To build your own release APK, create a
keystore:

> ⚠️ **Never use a demo key for Google Play.** Create your own private keystore and
> keep a safe backup — losing it means you cannot update your own app (unless you use
> Play App Signing key reset). Never upload your real keystore to a public repository.

Create your own keystore (run from the `android` folder):

```powershell
keytool -genkeypair -v -keystore app\my-upload-key.jks -storetype PKCS12 `
  -keyalg RSA -keysize 2048 -validity 10000 -alias my-key-alias
```

Then create `android/key.properties`:

```properties
storeFile=my-upload-key.jks
storePassword=<your store password>
keyAlias=my-key-alias
keyPassword=<your key password>
```

`storeFile` is resolved relative to `android/app/`. If `android/key.properties` does
not exist, the build script automatically falls back to debug signing so
`flutter build apk --release` still works for local testing.

`android/.gitignore` ignores `key.properties`, `*.jks` and `*.keystore`, so your real
signing files will not be committed to Git.

### App details

| Property | Value |
| --- | --- |
| Application ID | `com.warrantywallet.warranty_wallet` |
| Version name / code | `1.0.0` / `1` (from `pubspec.yaml` `version: 1.0.0+1`) |
| Minimum Android | 7.0 (API 24) |
| Target Android | 16 (API 36) |
| Compile SDK | 37 |

To change the version, edit `version: 1.0.0+1` in `pubspec.yaml` and rebuild.

### Icons and native splash (optional)

Launcher icons are already generated into `android/app/src/main/res/`. To change the
artwork, edit `tool/generate_icons.py` (or replace the PNGs in `assets/icon/`) and run:

```powershell
python -m pip install pillow
python tool\generate_icons.py
dart run flutter_launcher_icons
```

The notification status-bar icon is the white vector
`android/app/src/main/res/drawable/ic_notification.xml`. The native launch screen
colour (`#1565C0`, matching the Flutter splash) is set in
`android/app/src/main/res/values/colors.xml` and the two `launch_background.xml` files.

---

## 10. Testing

### Automated tests

```powershell
flutter analyze     # static analysis: 0 issues expected
flutter test        # runs all unit and widget tests
```

Expected result: **All tests passed!** (78 tests across 6 files).

| Test file | What it checks |
| --- | --- |
| `test/date_helper_test.dart` | Month arithmetic and end-of-month clamping, day counting, ISO dates, relative labels, ₹ currency and compact formatting, all form validators |
| `test/receipt_parser_test.dart` | Receipt parsing: brand, product, store, dates in several formats, grand total vs sub-total, warranty in months/years/separate line, blank and noisy text, invalid dates |
| `test/warranty_test.dart` | Status boundaries (30/31 days, expiry day, day after), progress calculation, model round-trip, claim letter content with and without a service centre, expired claim status, reminder schedule and notification IDs |
| `test/database_repository_test.dart` | Real SQLite (in-memory via `sqflite_common_ffi`): register, duplicate email, login, wrong password, profile update, change password, offline reset, warranty CRUD and isolation between users, service centre CRUD, claim CRUD and cascade delete |
| `test/app_state_test.dart` | End-to-end state: initial load, register + session restore, logout, dashboard counts and protected value, update/delete warranty, claims, service centres, profile/password/reset flows |
| `test/widget_test.dart` | Boots the real app widget with an in-memory database, passes splash → login, and checks empty-form validation messages |

> The database tests use the `sqlite3` Dart package's build hook, which downloads a
> small precompiled SQLite library the first time tests run. If your computer is
> offline for that first run, connect to the internet once or run the app on a
> device for manual testing.

### Manual testing on a phone or emulator

Follow `docs/TEST_PLAN.md`. It contains step-by-step cases for every screen, including
receipt scanning, reminder permissions, sharing claims and offline recovery. A quick
smoke test is:

1. Register → you land on the Dashboard.
2. Add a warranty expiring in 10 days → it appears under **Expiring soon** and the
   Dashboard totals update.
3. Scan or pick a receipt → review the pre-filled form → save.
4. Open the warranty → view the receipt → generate a claim → share or copy it → check
   **Claim history**.
5. Add a service centre → tap **Call** / **Email**.
6. Toggle expiry reminders on the Notifications screen.
7. Sign out and sign back in (and try Forgot Password with your email + phone).

---

## 11. Privacy and data notes

- All data stays in the app's private storage on the phone:
  - SQLite database: app databases folder / `warranty_wallet.db`
  - Receipts: app documents folder / `receipts/`
- Receipt OCR runs **on-device** with Google ML Kit; images and text are not uploaded
  by this app.
- The app adds no network permissions of its own. The built APK lists `INTERNET` and
  `ACCESS_NETWORK_STATE` only because they are merged from Google ML Kit's
  `com.google.android.datatransport:transport-backend-cct` library; the app never
  makes network requests itself and works fully offline.
- Uninstalling the app removes its database and receipts. Android's system backup may
  include app data if the user has backup enabled; the app does not send data
  anywhere itself.
- Password hashing uses 10,000 PBKDF2-HMAC-SHA256 iterations, which is appropriate for
  a local offline demo. For a production multi-user or online service, use a server
  with a stronger work factor and secure account recovery.
- Offline password recovery verifies the email + phone pair stored on the device. It is
  designed for a single-person local wallet, not against an attacker with physical
  access to the unlocked phone.

---

## 12. Troubleshooting

| Problem | What to do |
| --- | --- |
| `flutter` is not recognised | Add `C:\dev\flutter\bin` to `Path` (see Step 2) and reopen the terminal. |
| `Unable to locate Android SDK` | Set `ANDROID_HOME` (and `ANDROID_SDK_ROOT`) and make sure `android/local.properties` has the right `sdk.dir`. Delete `local.properties` and re-run `flutter pub get` if you moved machines. |
| Gradle complains about `compileSdk 37` or a missing platform | In Android Studio SDK Manager install **Android 17 (API 37)** and **Build-Tools 37.0.0**, then re-run the build. |
| `Android sdkmanager did not install NDK 28.2.13676358` | Install the NDK with `android sdk install "ndk/28.2.13676358"` (or SDK Manager → SDK Tools → NDK Side by side). Make sure it ends up in `C:\Android\Sdk\ndk\28.2.13676358`; if `android` installed it under `%LOCALAPPDATA%\Android\Sdk\ndk`, move that folder to your `ANDROID_HOME\ndk\` directory. |
| `Unsupported class file major version` / Java error | Make sure `JAVA_HOME` points to JDK 17 (not 8, 11 or 21) and open a new terminal. |
| Build fails with `SDK location not found` | Create `android/local.properties` containing `sdk.dir=C\:\\Android\\Sdk` and `flutter.sdk=C\:\\dev\\flutter` (or run `flutter pub get`, which writes it for you). |
| `Missing classes detected while running R8` mentioning ML Kit script recognizers | `android/app/proguard-rules.pro` contains the `-dontwarn` rules for the optional Chinese/Devanagari/Japanese/Korean recognizers (only Latin OCR is bundled). Make sure `android/app/build.gradle.kts` still references that file in `buildTypes.release.proguardFiles`, then rebuild. |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` when installing a rebuilt APK | The old copy was signed with a different key. Uninstall the previous app (`adb uninstall com.warrantywallet.warranty_wallet`) and install again. |
| Receipt OCR takes a few seconds or says no text found | ML Kit loads its model the first time; use a bright, flat, sharp photo. You can always type the details manually on the review form. |
| No expiry reminder notification | Check that the Notifications screen switch is on, Android Settings → Apps → WarrantyWallet → Notifications is allowed, and battery saver is not blocking the app. Inexact alarms can arrive a little after 9:00 AM. |
| Reminder permission was denied | Open the Notifications screen, turn the switch on and allow notifications when Android asks. If Android no longer shows the prompt, enable notifications in system settings. |
| Call / Email / WhatsApp button does nothing | No matching app is installed on the device. Install a phone/email/WhatsApp app or copy the claim text instead. |
| `flutter test` fails downloading SQLite | See the note in Section 10 — the first test run needs internet for the `sqlite3` build hook. |
| Build seems stuck | The first Gradle run downloads hundreds of megabytes. Wait a few minutes; if needed run `flutter clean`, then `flutter pub get` and build again. |
| Gradle runs out of memory | Close other heavy apps. `android/gradle.properties` is set to `-Xmx4G`; you can lower it to `-Xmx2G` if your computer has little RAM. |

---

## 13. Known limitations and notes

- **Offline only:** no cloud sync or multi-device sharing. Data lives on one phone.
- **Offline recovery:** "Forgot password" requires knowing both the registered email
  and phone number; there is no email/SMS OTP because there is no server.
- **Inexact reminders:** Android may delay a reminder slightly; exact timing would
  require the restricted exact-alarm permission.
- **OCR is heuristic:** receipts vary widely, so parsed values are suggestions only.
  Always review the form before saving.
- **Single currency:** amounts are entered and displayed in INR (`₹`).
- **Email cannot be changed** after registration in this offline version (name and
  phone can be edited).
- **WhatsApp:** if the selected service centre has a 10-digit Indian number, the chat
  opens with that number; otherwise WhatsApp opens with the text ready to send.
- **Flutter version:** the UI imports `package:material_ui/material_ui.dart`, which is
  the Material library for Flutter 3.47+ (Flutter 3.50 deprecates
  `package:flutter/material.dart`). Use Flutter 3.50.4 (or a compatible newer stable)
  as described in Section 8.

---

## 14. Command cheat sheet

```powershell
# One-time per terminal: load the tool paths used in this project
$env:JAVA_HOME='C:\dev\jdk17'; $env:ANDROID_HOME='C:\Android\Sdk'; $env:ANDROID_SDK_ROOT='C:\Android\Sdk'
$env:Path="C:\dev\flutter\bin;C:\dev\jdk17\bin;C:\Android\Sdk\cmdline-tools\latest\bin;C:\Android\Sdk\platform-tools;$env:Path"

flutter doctor -v                          # check the toolchain
flutter pub get                            # download packages
flutter analyze                            # static analysis
flutter test                               # automated tests (78)
flutter run                                # run on a connected device/emulator
flutter build apk --release                # build the release APK
flutter build appbundle --release          # build the Play Store AAB
adb install -r WarrantyWallet-v1.0.0-release.apk   # install the release APK
python tool\generate_icons.py              # regenerate icon artwork (needs Pillow)
dart run flutter_launcher_icons            # regenerate Android launcher icons
```
