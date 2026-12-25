# Wedding Halls - Flutter client

The mobile/web client for the multi-tenant Wedding Hall SaaS in the parent folder.
It talks to the existing REST API; no backend changes are needed beyond the
`GET /api/me/bookings` endpoint the app uses for a customer's own bookings.

## What it does

One login, three surfaces, chosen from the account:

* **Customer** - browse the public catalogue (city, minimum capacity, free date,
  search), open a hall with its packages, services and offers, book it, and see
  "My bookings" across every business under one account.
* **Owner / manager / staff** - the business dashboard: overview with the plan
  and its limits, halls with publish/unpublish, bookings with the status moves
  the API allows, customers, and the team. Staff get the read-only variant the
  server already enforces.
* **Platform admin** - the platform totals and every business, with
  approve/reject, suspend and reactivate.

Arabic and English with a language switcher in the app bar, and real RTL in
Arabic: the layout mirrors because the app relies on `Directionality`, not on
hardcoded left/right. All copy lives in `lib/l10n/app_en.arb` and
`lib/l10n/app_ar.arb`; there are no hardcoded strings in the screens.

## Run it

```bash
# 1. the API (from the repo root, one folder up)
npm install
npm run setup
npm run dev                 # http://localhost:3000

# 2. the app
cd flutter_app
flutter pub get
flutter run -d chrome       # or: flutter run -d <your device>
```

Point it somewhere else with a dart-define:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000
```

**Android emulator:** `localhost` inside the emulator is the emulator itself,
so use the host machine:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

Demo logins (password `Password123!` for all):

| account | email |
| --- | --- |
| platform admin | `admin@demo.test` |
| owner (2 halls) | `owner@nilegrand.test` |
| manager | `manager@demo.test` |
| staff | `staff@demo.test` |
| customer | `customer@demo.test` |

## Demo build (screenshots and client demos)

A normal build always opens on the login screen. A demo build can be driven from
the page URL, which is how the screenshots in this repo were taken:

```bash
flutter build web --release --dart-define=DEMO_MODE=true
# then open, for example:
#   /?demo=customer@demo.test&lang=ar&tab=0
#   /?demo=customer@demo.test&lang=ar&screen=hall&hall=<hallId>
#   /?demo=owner@nilegrand.test&lang=ar&tab=0
```

`DEMO_MODE` is a compile-time flag (`lib/core/demo.dart`): without the define the
constructor never reads the URL and the path is dead code. **Do not ship a demo
build to a client** - it skips the login screen with the seeded demo password.
Build without the define for anything real.

The API sets permissive CORS (`CORS_ORIGIN`, default `*`) so a browser build on
another port can call it; set `CORS_ORIGIN` to one origin in production.

## Versions

Verified against **Flutter 3.50.4 / Dart 3.14.4** (stable, December 2026), with
`flutter analyze` reporting zero issues and `flutter build web --release`
succeeding.

The project deliberately targets older SDKs too: `environment` allows Dart
`>=3.5.0` and Flutter `>=3.24.0`, and the app imports the conventional
`package:flutter/material.dart`. Newer Flutter versions mark that import as
deprecated in favour of `package:material_ui/material_ui.dart`; that notice is
suppressed in `analysis_options.yaml` with a comment, so the project stays
warning-free on both. Check yours with:

```bash
flutter --version     # upgrade if it is older than 3.24
```

## Layout

```
lib/
  core/           api client (base URL, bearer token, error codes), storage, formatting
  data/models/    one file per API shape, parsed from the real responses
  data/repositories/  auth, catalogue, booking, tenant, admin
  presentation/blocs/  auth, locale, catalogue, hall, booking, my bookings, tenant, admin
  presentation/screens/  the three surfaces + login + shell
  presentation/widgets/  AsyncView: loading, empty and error in one place
  l10n/           app_en.arb, app_ar.arb and the generated AppLocalizations
```

## How the gating works

* The API's error codes drive the UI: `PLAN_LIMIT_REACHED`, `PERMISSION_DENIED`,
  `NOT_A_MEMBER`, `NOT_FOUND` and `NETWORK_ERROR` each map to a message, and the
  entitlements endpoint (`GET /api/tenants/:id/entitlements`) decides what the
  dashboard offers before a call is even made.
* A 401 from any request clears the session and returns to the login screen
  (`ApiClient.onUnauthenticated` -> `AuthCubit.onUnauthenticated`).
* The token and the language choice persist in `shared_preferences`.

## Tests

```bash
flutter test        # 28 tests
```

* `test/api_client_test.dart` - bearer header, query building, API error codes
  (402 -> PLAN_LIMIT_REACHED), 401 -> sign-out hook, network failure -> NETWORK_ERROR,
  and that a 403 does *not* sign the person out.
* `test/cubits_test.dart` - AuthCubit (restore with and without a token, sign in,
  wrong password, a 401 dropping the session), TenantCubit (plan + limits +
  overview, failure handling, staff vs owner permissions) and CatalogueCubit
  (empty vs loading, filters passed through, a failure keeping the old data).
* `test/screens_test.dart` - the catalogue (English, Arabic with a real RTL
  direction check, empty state, failure + retry), hall detail (packages,
  services, booking action, Arabic copy), my bookings, the tenant overview
  (numbers, plan, staff read-only notice) and the admin list (approve vs
  suspend). Every screen is asserted against a mocked repository, so no screen
  can regress into a blank page without a test failing.

## Still missing
* No Android or iOS build has been produced here (no Android SDK in this
  environment); only the web build has been compiled and run.
* No screenshot automation for the inner screens: the app reaches them only
  after a real sign-in, so the visual check so far covers the login screen and
  the widget tests, not a photographed dashboard.
* Hall images are the app's gradient placeholders, same as the web app: there is
  no photo pipeline.
* Analytics in the app is the same numbers as the API returns, without charts.
