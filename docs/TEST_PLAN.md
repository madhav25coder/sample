# WarrantyWallet — Test Plan

This document lists the automated tests and step-by-step manual test cases for
WarrantyWallet v1.0.0.

- **Automated suite:** `flutter test` (78 tests) and `flutter analyze` (0 issues)
- **Manual testing:** run on a physical Android phone where possible (camera, dialer,
  email, WhatsApp and notifications are needed). An Android 13+ emulator works for
  most cases.
- **Suggested test data:** email `priya@example.com`, phone `9876543210`,
  password `secret123`.

---

## 1. Automated tests

Run from the project folder:

```powershell
flutter analyze
flutter test
```

| Test file | Tests | Coverage summary |
| --- | --- | --- |
| `test/date_helper_test.dart` | 26 | `AppDates.addMonths` clamping (31 Jan → 28/29 Feb), `daysBetween`, ISO dates, relative day labels, `Formatters` (months, phone, ₹ currency, compact lakh/crore), all `Validators` |
| `test/receipt_parser_test.dart` | 8 | Empty text, full Croma/Samsung receipt, Flipkart/Sony TV receipt, 24-month AC receipt, grand total vs sub-total, warranty in years and on a separate line, text with no receipt fields, invalid date 31/02/2026 |
| `test/warranty_test.dart` | 18 | Status at 31 days / 30 days / 0 days / −1 day, progress at 0 / 50% / 100% / before purchase, model `toMap`/`fromMap`, receipt path clearing, claim letter with and without a service centre, expired claim wording, `newReference` format, email subject, 3-slot reminder schedule, skipping reminders before purchase, unique notification IDs |
| `test/database_repository_test.dart` | 15 | Registration (hashed password, unique salt, lower-case email), login, wrong password, duplicate email, profile update, password change, offline reset, warranty CRUD, user data isolation, service centre CRUD, claim insert/status/delete, cascade delete |
| `test/app_state_test.dart` | 10 | Initial state, register and session restore, logout, dashboard counts and protected value, update moves status, delete removes claims, claim save/share/delete, service centre sorting, profile/password flow, offline reset flow |
| `test/widget_test.dart` | 1 | Real app boots from Splash → Login with an in-memory database; empty sign-in shows validation messages |

---

## 2. Manual test cases

### 2.1 First launch and authentication

| ID | Steps | Expected result |
| --- | --- | --- |
| AU-01 | Fresh install, open the app. | Blue branded splash with the shield logo, "Every warranty. One wallet." and a loading spinner; after about 1.5 s the Login screen appears. |
| AU-02 | On Login, tap **Sign In** with both fields empty. | Inline errors "Email is required" and "Password is required". Nothing is submitted. |
| AU-03 | Enter `priya@example` as email and tap **Sign In**. | Inline error "Enter a valid email address". |
| AU-04 | Tap **Create an account**. | Register screen opens with fields for full name, email, phone, password and confirm password. |
| AU-05 | Register with valid details (name `Priya Sharma`, email `priya@example.com`, phone `9876543210`, password `secret123`). | Account is created, you are signed in automatically and land on the Dashboard showing "Hi, Priya" (or greeting) and zero totals. |
| AU-06 | Sign out, then try to register again with `PRIYA@example.com`. | Error "An account with this email already exists." (emails are case-insensitive). |
| AU-07 | Sign in with `priya@example.com` and a wrong password. | Error "Incorrect email or password." (no hint about which field is wrong). |
| AU-08 | Sign in with the correct password. | Dashboard opens; the session is remembered if the app is closed and reopened. |
| AU-09 | Register with password `abcdefgh` (no number) or a short password. | Inline validation explains the password needs at least 8 characters including a letter and a number. |
| AU-10 | Register with password `secret123`, then sign out and sign in again. | Existing warranties, service centres and claims are loaded for that account. |

### 2.2 Forgot password (offline recovery)

| ID | Steps | Expected result |
| --- | --- | --- |
| AU-11 | Login → **Forgot password?** → enter the registered email with a **wrong** phone and a new password → submit. | Error "We could not verify that email and phone number." Password is unchanged. |
| AU-12 | Repeat with the registered email and the correct phone (formatting such as spaces or `+91` is ignored) and a valid new password. | Success message; return to Login. Old password no longer works; new password signs in. |

### 2.3 Dashboard (Home)

| ID | Steps | Expected result |
| --- | --- | --- |
| HO-01 | Sign in with no warranties. | Totals show 0, protected value ₹0, an empty-state message, and quick actions (Add Warranty, Scan Receipt, Generate Claim, Service Centres). |
| HO-02 | Add three warranties: one expiring in 90 days (price ₹60,000), one in 10 days (₹30,000), one already expired (₹20,000). | Dashboard shows Total 3, Active 1, Expiring soon 1, Expired 1 and protected value ₹90,000 (expired product excluded). |
| HO-03 | Tap each stat or quick action. | Expiring soon / expired sections list the correct products; quick actions open the matching screens. |
| HO-04 | Edit a warranty's expiry date so it moves from Active to Expired. | Dashboard counts update immediately after saving. |

### 2.4 Add / edit / delete warranty

| ID | Steps | Expected result |
| --- | --- | --- |
| WA-01 | Tap Add Warranty and tap **Save** with empty fields. | Inline errors for required fields (product name, brand, category, purchase date, price, warranty duration). |
| WA-02 | Enter product `Galaxy S24`, brand `Samsung`, category `Mobile & Tablet`, purchase date today, price `74999`, duration 1 year. | Expiry date field updates to one year later (31 Jan purchase + 1 month shows 28/29 Feb; test with a custom months value). |
| WA-03 | Save the warranty. | Returns to the previous screen with a success snackbar; the warranty appears in the list and Dashboard. |
| WA-04 | Add a warranty and attach a receipt photo from the gallery. | The receipt thumbnail/preview is shown on the details screen and opens full-screen with zoom. |
| WA-05 | Edit the warranty (change name/price, remove or replace receipt). | Changes are saved; replacing/removing the receipt cleans up the old image file. |
| WA-06 | Delete a warranty from the details screen or list menu → confirm. | Warranty and its claims are removed, totals update, a snackbar confirms deletion. Cancelling the dialog keeps the warranty. |
| WA-07 | Enter a price of `0`, `-5` or `abc`, or a phone/price with too many digits. | Inline validation errors; the form does not save. |

### 2.5 Warranty list, search and filters

| ID | Steps | Expected result |
| --- | --- | --- |
| WL-01 | Open the **Warranties** tab with several warranties. | All warranties are listed as cards with product, brand, status badge and expiry information. |
| WL-02 | Type part of a product name, brand, store or serial in the search box. | List filters live; clearing the search (`X`) restores the full list. |
| WL-03 | Tap filter chips **All**, **Active**, **Expiring soon**, **Expired** in turn. | Only matching warranties are shown and each chip shows the right count. Chips sum to the total. |
| WL-04 | Search for text that matches nothing. | Friendly "no matches" empty state with a **Clear search** button. |
| WL-05 | Tap a warranty card. | Warranty details screen opens with progress timeline, purchase details, receipt, reminder schedule and claim section. |

### 2.6 Receipt scanner and OCR

| ID | Steps | Expected result |
| --- | --- | --- |
| SC-01 | Open the central **Scan** tab. | Scanner screen shows hero, preview area, **Take Photo** and **Choose from Gallery** buttons and tips. |
| SC-02 | Choose a clear photo of a printed electronics receipt from the gallery. | Image previews, OCR runs (first run may take a few seconds), then the **Review Receipt** form opens with recognised values filled in and a banner showing how many fields were detected. |
| SC-03 | Expand the "scanned text" section on the review form. | Raw OCR text is visible for reference. |
| SC-04 | Edit any prefilled field and tap **Confirm & Save Warranty**. | Warranty is saved with the receipt; Warranty Details opens showing the receipt image. |
| SC-05 | Start a scan, wait for the review form, then press Back without saving. | Temporary receipt image is discarded; no warranty is created. |
| SC-06 | Choose a photo with no readable receipt text (or cancel the picker). | Cancelling does nothing. Unreadable images still open the manual form with a clear warning; you can fill fields by hand. |
| SC-07 | Tap **Take Photo** on a real device and capture a receipt. | Camera permission prompt appears (first time); captured image goes through the same OCR → review flow. |
| SC-08 | On Warranty Details, tap the receipt image. | Full-screen receipt viewer opens; pinch to zoom works; Back returns. |

### 2.7 Expiry reminders and notifications

| ID | Steps | Expected result |
| --- | --- | --- |
| NT-01 | First warranty save on Android 13+. | System notification permission prompt appears. Allowing keeps reminders on; denying turns reminders off and the Notifications screen reflects that. |
| NT-02 | Open Profile → **Expiry reminders** (or Notifications). | Screen shows the reminder switch, the 30-day / 7-day / expiry-day explanation, and lists of expiring-soon and expired warranties. |
| NT-03 | With reminders off, tap the switch on and allow permission. | Switch turns on; existing warranties are re-scheduled. |
| NT-04 | Create a warranty expiring 5 days from now. Open its details screen. | Reminder schedule shows the 30-day reminder as not applicable (would fall before purchase/expiry window), and 7-day + expiry-day reminders as scheduled. |
| NT-05 | Create a warranty expiring in 60 days. | All three reminders are scheduled (30 days before, 7 days before, expiry day). |
| NT-06 | Turn the switch off. | Reminders are cancelled; switch shows Off and the Profile menu subtitle says "Off". |
| NT-07 | Optional on emulator: set a warranty to expire tomorrow, keep reminders on, leave the app backgrounded overnight or change the device date/time appropriately. | A notification "Warranty expires today" appears at about 9:00 AM local time with the product name and expiry date. |
| NT-08 | Reboot the phone (or wait for an app update) with reminders enabled. | Reminders are restored by the boot receiver. |

### 2.8 Service centres

| ID | Steps | Expected result |
| --- | --- | --- |
| SV-01 | Open the **Service** tab with no contacts. | Empty state with **Add Service Centre** button. |
| SV-02 | Add a centre with name and phone only. | Saves and appears in the list. |
| SV-03 | Add a centre with neither phone nor email. | Error: add at least a phone number or an email address. |
| SV-04 | Add a centre with an invalid email or short phone. | Inline validation errors. |
| SV-05 | Search by name, brand, city or phone. | List filters live; clear search restores all contacts. |
| SV-06 | Tap **Call** on a contact with a phone number. | Dialer opens with the number pre-filled. |
| SV-07 | Tap **Email** on a contact with an email. | Email app opens with subject "Service request – <centre name>" addressed to the contact. |
| SV-08 | Edit a centre and delete another (via ⋮ menu → confirm). | Changes persist; deleting asks for confirmation first. |
| SV-09 | If no dialer/email app exists on the device. | A red snackbar explains that no app is available. |

### 2.9 Claim generator and claim history

| ID | Steps | Expected result |
| --- | --- | --- |
| CL-01 | Open Claim Generator with no warranties saved. | Empty state "Add a warranty first" with an **Add Warranty** button. |
| CL-02 | From a warranty details screen tap **Generate Claim Request**. | Generator opens with that product preselected. |
| CL-03 | Select a product, leave the issue empty and tap **Generate Claim Request**. | Validation asks you to describe the problem (at least 10 characters). |
| CL-04 | Type an issue and tap suggestion chips. | Text is appended neatly (with a ". " separator) and the preview updates live. |
| CL-05 | Select an optional service centre. | Preview adds "To, …" and the centre's details; helper text explains the Email button will use the centre's email if present. |
| CL-06 | Tap **Generate Claim Request**. | Success snackbar; claim gets a `WW-yyyyMMdd-NNNN` reference, status **Generated**, and action buttons appear (Share, Email, WhatsApp, Copy text). |
| CL-07 | Tap **Share**. | Android share sheet opens with the claim text; claim status changes to **Shared** in the green panel. |
| CL-08 | Tap **Email**. | Email app opens with the subject "Warranty Claim – Brand Product", body = claim, and recipient = centre email if one was selected; status becomes Shared. |
| CL-09 | Tap **WhatsApp** (WhatsApp installed). | WhatsApp opens a chat with the claim text (or a chat with the centre's 10-digit number when available); status becomes Shared. |
| CL-10 | Tap **Copy text**. | Snackbar confirms copying; paste into any app shows the complete claim; status becomes Shared. |
| CL-11 | Tap **Create another claim**. | Form resets for a new claim with a fresh reference. |
| CL-12 | Open **Claim history** (AppBar icon, or Profile menu). | All saved claims are listed with reference, product, status and timestamp. Tapping opens a bottom sheet with full text, Share, Copy and Delete. |
| CL-13 | In history, delete a claim → confirm. | Claim is removed from history; the warranty remains. |
| CL-14 | Generate a claim for an **expired** warranty. | A yellow warning explains the warranty expired; generation is still allowed and the claim states it was expired. |
| CL-15 | Save a claim, then edit the product/issue/centre before sharing. | The previously generated claim panel is cleared and a fresh reference is prepared, so edited details are saved as a new claim. |

### 2.10 Profile and account

| ID | Steps | Expected result |
| --- | --- | --- |
| PR-01 | Open the **Profile** tab. | Profile header shows initials, full name, email, phone, member-since date and stats (warranties, claims, centres). |
| PR-02 | **Edit profile** → change name and phone → Save. | Snackbar "Profile updated."; header and initials update; generated claims use the new details. |
| PR-03 | **Change password** → wrong current password. | Error "Your current password is incorrect." |
| PR-04 | **Change password** with matching new passwords. | Snackbar "Password updated."; sign out and verify the old password fails and the new one works. |
| PR-05 | **Expiry reminders** and **Claim history** and **Service centres** rows. | Open the corresponding screens with correct counts/status. |
| PR-06 | **About WarrantyWallet**. | Dialog shows version 1.0.0, offline/privacy note and ₹ currency note. |
| PR-07 | **Sign Out** → Cancel, then again → Sign Out. | Cancel keeps you signed in. Confirming returns to Login; reopening the app stays on Login; data still exists after signing in again. |
| PR-08 | Press Android Back on Home. | Exits the app (no crash). From another tab, Back first returns to the Home tab. |

### 2.11 Offline, persistence and device checks

| ID | Steps | Expected result |
| --- | --- | --- |
| OF-01 | Turn on airplane mode (or disable Wi-Fi and mobile data) and use the whole app. | Everything works: register/login, warranties, scanning, reminders, claims, service centres. |
| OF-02 | Force-close and reopen the app while signed in. | Lands on the Dashboard with all data intact. |
| OF-03 | Rotate the phone or use a large font scale. | Screens remain usable; no overflow errors; text size is capped at 1.2× by the app. |
| OF-04 | Check Android Settings → Apps → WarrantyWallet → Permissions. | No dangerous runtime permissions are requested at install time; Android 13+ asks for Notifications on the first warranty save. Camera access is handled by the system camera app when taking a receipt photo. (`INTERNET` and `ACCESS_NETWORK_STATE` are listed as normal permissions merged from ML Kit's telemetry transport library.) |
| OF-05 | Check the launcher. | Custom blue shield-and-check icon; Android 13+ themed icon appears when themed icons are enabled. |
| OF-06 | Swipe up in the recents view / check the app switcher. | App is labelled "WarrantyWallet". |

---

## 3. Release build verification

| Check | How | Expected |
| --- | --- | --- |
| APK exists | `Get-Item build\app\outputs\flutter-apk\app-release.apk` | File exists, tens of MB in size |
| APK installs | `adb install -r WarrantyWallet-v1.0.0-release.apk` | `Success` |
| App label | Launcher / app info | `WarrantyWallet` |
| Version | Android Settings → Apps → WarrantyWallet | `1.0.0` |
| Package | `adb shell pm list packages \| findstr warrantywallet` | `package:com.warrantywallet.warranty_wallet` |
| Signing | `apksigner verify --print-certs <apk>` (build-tools) | Valid signature from the configured keystore (demo "WarrantyWallet Demo" certificate) |
| Permissions | `aapt2 dump badging WarrantyWallet-v1.0.0-release.apk` | `POST_NOTIFICATIONS`, `VIBRATE`, `RECEIVE_BOOT_COMPLETED`; plus `INTERNET` and `ACCESS_NETWORK_STATE`, which are merged from ML Kit's `datatransport` library (the app makes no network calls). |
| Release performance | Compare with debug build | Smooth scrolling, fast startup, no debug banner |

> The shipped release APK is signed with the **demo keystore** described in the
> README. Replace it before publishing to Google Play.
