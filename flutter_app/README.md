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

## Design system

The client reuses the web app's visual language rather than inventing a second
one, so the two products read as one product:

* **Colour** - the same violet (`#6D28D9`) for primary actions and the active
  destination, the same light page background, and the same tinted surfaces for
  cards. Status colours (amber pending, teal confirmed, rose cancelled) match
  the web dashboard.
* **Shape** - 16px card radius, soft elevation, 12-14px inner radius for
  sub-cards (packages, chips).
* **Hall art** - a deterministic gradient banner derived from the hall name with
  a ring pattern and an initial medallion, exactly like the web catalogue, plus
  an optional discount badge. No stock photos.
* **Cards carry content** - a catalogue card shows the banner, name, business,
  city and capacity, up to three amenity chips, the starting price and a
  "View hall" action. A wide screen gets three columns, a tablet two, a phone
  one.
* **Dashboards use stat cards** - icon tile, label, then the number, tinted per
  metric, with the plan shown as a card with its status and a hall meter.
* **Width** - content is capped at 1120px and centred (`ContentFrame`) so lists
  do not stretch into unreadable lines on a large screen, while the lists
  themselves still fill the frame.
* `lib/presentation/widgets/hall_visual.dart` (palette, banner, frame) and
  `lib/presentation/widgets/stat_card.dart` hold these pieces; screens compose
  them instead of hand-rolling their own card styles.

## Brand: icon, splash, intro, background

The mark is an arch (a hall doorway) on a step, with a gold sparkle. It is drawn
once and reused everywhere, so the launcher icon, the splash and the in-app mark
are the same shape.

* **Source of truth** - `assets/brand/*.svg`. The geometry lives in
  `tool/generate_brand_assets.py`; run `python3 tool/generate_brand_assets.py`
  after changing it (needs ImageMagick) to rewrite the SVGs and the PNGs.
* **Launcher icons** - `dart run flutter_launcher_icons`. Generates the Android
  legacy mipmaps, the adaptive icon (background gradient, foreground, and the
  Android 13+ monochrome layer the system tints), the iOS `AppIcon` set at every
  size, and the web favicon plus PWA icons and manifest.
* **Native splash** - `dart run flutter_native_splash:create`. Brand violet
  `#4C1D95` with the mark centred, including the Android 12+ splash API
  (`android_12` block in `pubspec.yaml`), the iOS storyboard and the web splash.
  A dark-mode variant uses `#2E1065`. The splash colour matches the intro's
  gradient, so there is no white flash between them.
  The web splash's mark size is set by a small CSS rule in `web/index.html`;
  `flutter_native_splash:create` rewrites that block, so re-apply it if you
  regenerate the splash.
* **Intro** - `lib/presentation/widgets/brand_intro.dart`. The mark scales and
  fades in over the brand gradient, holds, then fades out and hands off to the
  app. 1.15s total, one `AnimationController`, no animation package. All four
  timings are constants at the top of the class; change them there. The platform
  reduce-motion setting skips the intro entirely.
* **Mark in app** - `lib/presentation/widgets/brand_mark.dart` paints the same
  geometry with a `CustomPainter`; the login screen shows it on the gradient
  tile.
* **Background** - `Brand.page` (`lib/core/brand.dart`) is `#F9F4EC`, a warm
  ivory applied through the theme's `scaffoldBackgroundColor`, not per screen.
  It replaced the old grey-lavender `#F6F5FB`: warm enough to feel considered
  next to the violet, light enough that white cards still separate from it.
  `Brand.pageSunken` (`#F3EBDD`) is the slightly deeper tone for surfaces that
  sit on the page.

A demo build can pin one intro frame for screenshots with `?intro=0.6`
(0 to 1 of the timeline). Normal builds never read it.

## Tests

```bash
flutter test        # 32 tests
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
* `test/brand_test.dart` - the intro hands off to the app when it finishes, a
  pinned frame never hands off, and reduced motion skips it.
* One test is there specifically for the catalogue card: it asserts the card
  renders its gradient header and initial, its price, its amenity chip and its
  "View hall" button, so the card cannot silently degrade into an empty white
  rectangle again.

## Still missing
* No Android or iOS build has been produced here (no Android SDK in this
  environment); only the web build has been compiled and run.
* Screenshots of the inner screens come from a demo build
  (`--dart-define=DEMO_MODE=true` plus `?demo=<email>&screen=...`); that flag is
  a review aid, not a feature to ship. A normal build never reads it.
* Hall images are the app's gradient placeholders, same as the web app: there is
  no photo pipeline.
* Analytics in the app is the same numbers as the API returns, without charts.
