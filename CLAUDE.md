# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

KapalTime — a Flutter (Android/iOS) haircut appointment booking app built by a student team ("Team Codex"). Two user roles are live: **customer** and **barber**. **Admin** appears in the role picker but has no authentication behind it. Backend is Firebase (Auth + Cloud Firestore, project `kapaltime`). Only Android has Firebase config (`android/app/google-services.json`); there is no `GoogleService-Info.plist` for iOS.

## Commands

```bash
flutter pub get
flutter run                                              # uses live Firebase project
flutter run --dart-define=USE_FIREBASE_EMULATOR=true     # local emulators (debug only)
flutter analyze lib                                      # lints: flutter_lints (analysis_options.yaml)
flutter test                                             # all widget tests
flutter test test/search_barber_shops_screen_test.dart   # single file
flutter test --plain-name "filters by search query"      # single test by name
dart run tool/check_app_validators.dart                  # plain-Dart checks for AppValidators
```

`test/widget_test.dart` is the stale Flutter counter template and fails; it does not test this app.

### Firebase emulator / rules

- `firebase.local.json` is the config that holds the Firestore rules path and emulator ports (auth 9099, firestore 8080, UI 4000). The root `firebase.json` holds only FlutterFire metadata.
- Start emulators: `firebase emulators:start --config firebase.local.json --project demo-kapaltime`
- In emulator mode `main.dart` creates a separate named Firebase app with project `demo-kapaltime` and connects to `10.0.2.2` (the Android emulator's host alias). Google Sign-In is disabled there.
- Deploy rules: `firebase deploy --only firestore:rules --project kapaltime --config firebase.local.json`. The live rules may hold blocks added in the console by teammates, so check the console before overwriting.

## Architecture

MVVM with Provider: `screens/` → `viewmodel/` (ChangeNotifier) → `repo/` (abstract interface + `*_impl.dart`) → Firebase.

- **Wiring**: `main.dart` initializes Firebase, builds `UserRepoImpl(auth, db)` and provides a single app-wide `UserViewModel` via `ChangeNotifierProvider`. Navigation is imperative `Navigator.push`/`pushAndRemoveUntil` with `MaterialPageRoute` (no named routes). App flow: `SplashScreen` → `LoginScreen` → `CustomerDiscoverScreen` (customer) or `BarberHomeScreen` (barber).
- **ViewModel conventions** (`user_view_model.dart`): every action returns `Future<bool>`, guards on `loading`, and stores the raw exception string in `error`. Screens turn that into UI text with `AppMessage.friendlyError(error)`, which matches substrings such as Firebase error codes and custom codes like `email-not-verified` and `wrong-role-barber`. To add a new failure case, throw an exception whose message contains a code, then map it in `lib/widgets/app_message.dart`.
- **Auth rules enforced in `UserRepoImpl`**: login and Google login require a verified email (`requireVerifiedUser`). Registration creates the Auth user, writes the Firestore profile, sends verification, then the screen signs the user out. If the profile write fails, the half-created Auth account is deleted. `deleteAccount` re-authenticates first and restores the profile document if the Auth delete fails.
- **Roles**: `UserModel.role` is `'customer'` (default for older docs without the field) or `'barber'`; barbers also have `shopName`. `UserViewModel.login(..., role:)` rejects accounts whose saved role differs from the role selected on screen. Google Sign-In is customer-only. Both login and register screens use `AuthLayout` with a `selectedRole` index (0 customer, 1 barber, 2 admin).
- **Firestore schema is locked by `firestore.rules`**: `users/{uid}` uses `hasAll`/`hasOnly` on an exact key list. **Any field added to `UserModel.toMap()` must also be added to `validUser()` in `firestore.rules` and deployed**, otherwise every profile write fails with `permission-denied`. Role cannot change after creation. Profile photos are stored inline as base64 (≤384 KB raw, enforced in `prepareModel`).
- **Barber side is mostly UI on placeholder data**: `screens/barber_*.dart` + `widgets/barber_*.dart` use their own palette in `constants/barber_theme.dart` (`BarberColors`, Manrope font), separate from the customer `constants/app_colors.dart`. `BookingRepoImpl` is an in-memory fake with sample bookings and timer-driven demo events, not Firestore. `BookingViewModel` is not registered in `main.dart`; `barber_today_screen.dart` constructs it locally.
- Several files sit loose in `lib/` (`barber_details_screen.dart`, `search_barber_shops_screen.dart`, `review.dart`). `widgets/shop_model.dart` is a model that lives in `widgets/`.

## Conventions

- Phone numbers are Nepali: entered via `NepalPhoneField`, stored as `+977…` through `AppValidators.internationalPhone`. Name validation accepts Unicode (Devanagari) letters.
- Form validation lives in `lib/utils/app_validators.dart`; extend `tool/check_app_validators.dart` when changing it.
- Team workflow (README): feature branches + pull requests; do not push unfinished work to `main`.
