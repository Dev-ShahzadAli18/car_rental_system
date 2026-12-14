# Car Rental System — Architecture and 10-Day MVP Plan

## Purpose and scope

This document records the current project structure, a feature-based architecture
using Provider, ownership boundaries for future changes, and a time-boxed MVP
plan. The architecture below is a target plan, not a claim that the current
source has already been reorganized.

## Change-scope rule

When a task names a screen, feature, or module:

1. Change only the files listed under that module in this document.
2. Do not edit another module, reformat unrelated code, rename unrelated files,
   or make unrelated wording changes.
3. If the requested feature cannot be completed without changing a shared file
   or another module, stop and identify the exact dependency and files first.
   Make cross-module changes only when the user explicitly approves them.
4. Before editing, state the intended files. After editing, report the files
   actually changed and check that no out-of-scope files were touched.
5. Add or update tests only for the behavior in the requested module.

This rule takes precedence over convenience. A shared widget or shared model is
not permission to change every screen that uses it.

## Project review: current state

The project is a Flutter application with its Dart app under `lib/`, a single
widget-test file under `test/`, and platform scaffolding for Android, iOS,
macOS, web, Linux, and Windows. The `figma-design/` directory contains exported
design-reference images. Generated output such as `build/` and `.dart_tool/` is
not application source and should not be edited by hand.

### Implemented and prototype behavior

- **Authentication and onboarding:** onboarding screens and email/password
  sign-in/sign-up UI exist. `AuthService` calls Firebase Authentication.
  Google sign-in and password reset currently show demo messages.
- **Cars:** home, search, filters, car details, and favorites UI exist. Car and
  brand information comes from in-memory mock lists; Firestore is a dependency
  but is not currently used by Dart feature code.
- **Booking:** a booking-details form and stepper are present, but dates,
  availability, and total pricing are sample/static values.
- **Payment:** card and wallet UI plus a confirmation modal are present; no
  payment gateway or real transaction is implemented. Do not store real card
  details in Firestore or app state.
- **Communication:** inbox and chat screens use mock contacts and messages;
  sending a message only updates the in-memory screen list.
- **Notifications:** the screen displays sample notification content rather
  than loading persisted or push notifications.
- **Profile:** profile reads the current Firebase Authentication user and
  supports sign-out. Most other menu actions are placeholders.
- **State:** screens primarily use local `State`/`setState`. Provider is not
  currently listed in `pubspec.yaml` or used in `lib/`.
- **Tests:** `test/widget_test.dart` currently contains widget coverage for the
  splash/onboarding flow, login UI, and bottom navigation/profile rendering.
- **Platform setup:** Firebase configuration in `lib/firebase_options.dart` has
  Android and web options; iOS, macOS, Windows, and Linux throw
  `UnsupportedError`. Configure each intended platform before relying on
  Firebase there. iOS CocoaPods/Xcode deployment settings are currently at
  iOS 15. Android uses the Google Services Gradle plugin.
- **Documentation:** the existing `README.md` is still Flutter's starter
  template and does not describe this app.

## Module count and ownership

There are **8 logical modules**: **7 feature modules** and **1 shared app
foundation**. Keep ownership explicit so a change in one feature stays within
that feature.

| # | Module | Responsibility | Current files owned by this section |
|---|---|---|---|
| 1 | Authentication & onboarding | Onboarding, sign-in/sign-up, auth session and sign-out | `lib/screens/Auth/boarding_screen.dart`, `lib/screens/Auth/login_screen.dart`, `lib/screens/Auth/splash_screen.dart`, `lib/functions/boarding.dart`, `lib/services/auth_service.dart`, `lib/widgets/boardingitem.dart` |
| 2 | Cars & discovery | Home, search, brand/filter selection, car details, favorite state and car reviews | `lib/screens/home/home_screen.dart`, `lib/screens/search/search_screen.dart`, `lib/screens/car_details/car_details_screen.dart`, `lib/models/car_model.dart`, `lib/models/brand_model.dart`, `lib/widgets/brand_item_card.dart`, `lib/widgets/car_card.dart`, `lib/widgets/car_feature_card.dart`, `lib/widgets/filter_bottom_sheet.dart`, `lib/widgets/rating_stars.dart`, `lib/widgets/review_card.dart` |
| 3 | Booking | Rental dates, renter details, availability and booking summary | `lib/screens/booking/booking_details_screen.dart`, `lib/widgets/booking_stepper.dart`, `lib/widgets/selection_pill.dart`, `lib/widgets/price_breakdown_tile.dart` |
| 4 | Payments & confirmation | Payment-method selection and booking payment result | `lib/screens/payment/payment_methods_screen.dart`, `lib/widgets/congratulations_modal.dart`, `lib/widgets/credit_card_widget.dart`, `lib/widgets/digital_wallet_button.dart` |
| 5 | Communication | Inbox, contacts and conversations | `lib/screens/communication/inbox_screen.dart`, `lib/screens/communication/chat_screen.dart`, `lib/models/chat_message_model.dart`, `lib/widgets/chat_bubble.dart` |
| 6 | Notifications | Notification list, unread state and notification display | `lib/screens/notifications/notifications_screen.dart`, `lib/models/notification_model.dart`, `lib/widgets/notification_tile.dart` |
| 7 | Profile & account | User profile, account actions and preferences | `lib/screens/profile/profile_screen.dart`, `lib/widgets/profile_menu_tile.dart` |
| 8 | App foundation & shared UI | App startup, navigation shell, design tokens, responsive helpers and reusable controls | `lib/main.dart`, `lib/screens/main_nav_wrapper.dart`, `lib/utils/`, `lib/widgets/app_input_field.dart`, `lib/widgets/custom_app_bar.dart`, `lib/widgets/custom_bottom_nav_bar.dart`, `lib/widgets/custom_button.dart`, `lib/widgets/custom_container.dart`, `lib/widgets/custom_search_bar.dart`, `lib/widgets/custom_text_field.dart`, `lib/widgets/section_header.dart`, `lib/screens/preview/design_system_preview.dart` |

`lib/firebase_options.dart` and platform-specific Firebase configuration belong
to app/platform setup. `pubspec.yaml` belongs to dependency setup. Do not change
either as a side effect of a feature task; explain and obtain approval when a
feature genuinely requires it.

## Target feature-based structure

Move files incrementally when requested; do not perform a broad migration as
part of an unrelated feature fix. The following structure is the intended
destination:

```text
lib/
  main.dart
  app/
    app.dart
    app_providers.dart
    router.dart
  core/
    theme/
    responsive/
    widgets/
  features/
    auth/
      data/auth_repository.dart
      presentation/providers/auth_provider.dart
      presentation/screens/
      presentation/widgets/
    cars/
      data/car_repository.dart
      domain/models/
      presentation/providers/
      presentation/screens/
      presentation/widgets/
    booking/
      data/booking_repository.dart
      domain/models/
      presentation/providers/booking_provider.dart
      presentation/screens/
      presentation/widgets/
    payments/
      data/payment_repository.dart
      presentation/providers/payment_provider.dart
      presentation/screens/
      presentation/widgets/
    communication/
      data/chat_repository.dart
      domain/models/
      presentation/providers/chat_provider.dart
      presentation/screens/
      presentation/widgets/
    notifications/
      data/notification_repository.dart
      presentation/providers/notification_provider.dart
      presentation/screens/
    profile/
      presentation/providers/profile_provider.dart
      presentation/screens/
```

Keep a feature's UI, Provider, model, and repository together in that feature.
Put only genuinely reusable design elements and app-level services in `core/`.
Avoid moving files across module boundaries unless the task specifically asks
for the migration.

## Provider state-management rules

After approval to adopt Provider:

- Add the `provider` package to `pubspec.yaml`; do not add it in a feature-only
  change unless that feature task includes Provider adoption.
- Register app-level dependencies/providers once at the app root with
  `MultiProvider`. Use `Provider` for repositories/services and
  `ChangeNotifierProvider` for feature state.
- Give each feature its own focused `ChangeNotifier` (for example
  `AuthProvider`, `CarProvider`, `BookingProvider`, and `ChatProvider`). Avoid
  a single provider that owns the whole app.
- Keep Firebase/network reads and writes in repositories. Providers call the
  repository and expose state such as loading, data, empty, and error; widgets
  render that state and dispatch user actions.
- Read state with `context.watch`/`Consumer`, use `context.select` for narrow
  rebuilds, and call actions with `context.read`.
- Preserve small, purely local presentation state locally when it does not
  represent feature/business state (for example, whether a password is
  temporarily obscured).
- Test provider behavior with focused unit tests and test screens with the
  providers they require. Do not make widgets directly access Firestore.

## 10-working-day MVP build plan

This schedule assumes one developer, the existing Flutter UI is retained, a
Firebase project is available, and the deliverable is a customer-side MVP.
Production payment processing, a vehicle-owner/admin portal, full real-time
chat, and production push notifications are not included unless separately
scoped. These integrations require provider accounts, credentials, rules, and
additional validation.

| Day | Main work | End-of-day outcome |
|---|---|---|
| 1 | Confirm MVP requirements, establish the feature boundaries, wire Provider and app routing, verify Firebase config for target platforms | App starts with providers registered; platform configuration gaps are documented |
| 2 | Authentication & onboarding: validation, Firebase email/password flow, session state, sign-out and auth tests | A user can create an account, sign in, and sign out |
| 3 | Cars data layer: car/brand models, repository interface and Firestore-backed car loading; retain a controlled mock/demo path for development | Cars are loaded through a repository with loading, empty and error states |
| 4 | Home/search: brand selection, text search, filters, sorting and responsive results using `CarProvider` | Discovery screens use one consistent source of car state |
| 5 | Car details and favorites: detail display, favorite persistence, owner/contact UI and review data boundary | A selected car opens correctly and favorite changes persist |
| 6 | Booking: renter data, validated pickup/return dates, availability check, rental duration and calculated price summary | Valid bookings can be created and invalid/unavailable dates are rejected |
| 7 | Payments & confirmation: define the payment interface, integrate an agreed sandbox if credentials are ready, otherwise deliver a clearly marked non-production confirmation flow | Payment success/failure states are handled without storing raw card data |
| 8 | Communication and notifications: implement the agreed MVP persistence path for conversations and notification items; add focused provider tests | Data-backed inbox/notification behavior for the MVP scope |
| 9 | Profile/account integration, error/loading/empty states, accessibility and navigation integration across features | End-to-end customer flow is connected and regression issues are fixed |
| 10 | Run analyzer and tests, verify Android/iOS builds, smoke-test the core booking flow, fix release-blocking issues and prepare handoff | Test evidence and a buildable MVP for the agreed target platforms |

### MVP acceptance checklist

- Sign-up, sign-in, session restoration and sign-out behave correctly.
- Cars load through a repository; search and filters combine predictably.
- Booking validates dates and availability and calculates its displayed total.
- Payment UI never persists raw card data; production charges use a payment
  provider's approved SDK/backend flow.
- Loading, empty and error states are visible rather than silently replaced by
  success-looking sample data.
- The core user journey is covered by targeted tests and smoke-tested on each
  agreed platform.
- Firebase options and platform minimums are configured for every platform in
  the release scope.

## Working agreement for future feature requests

For each request, identify its module from the ownership table, list the exact
files in scope, make only the requested change in those files, and run the
smallest relevant test or analyzer command. Do not start a second module or
perform architecture cleanup unless requested. If a necessary shared or
cross-module change is discovered, stop and ask before expanding the file list.
