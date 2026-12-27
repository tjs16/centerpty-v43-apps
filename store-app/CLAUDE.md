# 6amMart Store App — CLAUDE.md

Vendor (store owner / provider) app of **6amMart Multi Vendor**, version **4.3**
(`AppConstants.appVersion`, pubspec `1.0.1+3`). Flutter + **GetX** (state, DI, routing).
Package `sixam_mart_store`. Flutter SDK 3.44.7, Dart `^3.10.0`. Backend: Laravel 6amMart, all
endpoints under `/api/v1/...`, base URL in `AppConstants.baseUrl` (currently the **test** server).

## Read first

**Start every chat with `.docs/CONTEXT.md`** — current work, how we work, standing decisions and the daily log.
At the end of a working day, add that day's entry there.

| Need | Where |
|---|---|
| Current work, decisions, daily log | `.docs/CONTEXT.md` |
| Where files live (folders, feature catalogue, naming, startup) | skill `project-structure` |
| How each layer is written (API client → repository → service → controller → screen, DI, routing, theme) | skill `code-structure` |
| Add a feature / an endpoint / translation keys | skills `add-feature`, `add-api-endpoint`, `add-translation-key` |
| Multi-vendor (business vs store level, pending stores, backend questions) | `.docs/MULTISTORE_CONTEXT.md` |
| What v4.3 built, PRs, commits, open items | `.docs/6amMart_Multivendor_App_v4.3.md` |
| Backend API contract (multi-vendor) | `vendor-app-api-tracker.md` (repo root; the server wins when they disagree) |

## Commands

```bash
flutter pub get
flutter analyze lib/features/<feature>     # analyze what you changed; fix every issue you introduced
flutter test                               # tests mirror lib/ under test/
flutter run
```

## Architecture in one line

`Screen → Controller → ServiceInterface → RepositoryInterface → ApiClient`, each behind an
interface, registered in `lib/helper/get_di.dart`. Feature code lives in `lib/features/<feature>/`
(rental under `features/rental_module/`, service under `features/service_module/`). Copy
`lib/features/coupon/` for a new feature.

## Conventions

- Imports are absolute: `package:sixam_mart_store/...`.
- Controllers: `GetxController implements GetxService`, private field + getter + `update()`,
  `GetBuilder` in screens. **No `.obs` / `Obx`.** `null` means "not loaded", `[]` means empty.
- Endpoints only as constants in `lib/util/app_constants.dart`; parse responses through the
  `api_response.dart` getters (`contentMap`, `dataList`, `pagination`, `successMessage`).
- Reads use the default `handleError` (ApiChecker shows the error); writes use
  `handleError: false` and the controller shows the message.
- Styling: `Dimensions.*`, `robotoRegular/Medium/Bold.copyWith(...)`, colours from
  `Theme.of(context)` / `ColorScheme` only — no hard-coded colours, no custom theme classes.
- Images only through `lib/util/images.dart`.
- Every new user-facing string goes into **all four** `assets/language/{en,ar,bn,es}.json`.
- Reuse `lib/common/widgets/` (`CustomButtonWidget`, `CustomImageWidget`, `showCustomBottomSheet` …)
  before writing a new widget. On white backgrounds use `ShimmerBox`
  (`provider_profile/widgets/provider_shimmer_widgets.dart`); the common shimmer is invisible there.
- New business-level code is named "provider" and lives in `features/provider_profile/` or
  `features/home/` (provider home).

## Multi-vendor essentials

- Two levels. **Business** = the provider and all stores, no `storeId` header, `ProviderHomeScreen`.
  **Store** = one store, `storeId` + `moduleId` headers, `DashboardScreen`.
- Switch only through `AuthController.switchToStore(...)` / `switchToBusiness()`; the routing
  decision is `RouteHelper.mainScreen()`.
- Store-only endpoints must not be called at business level (they answer 403). At business level
  `ProfileController.modulePermission` is always `null` — don't wait on it there.
- Pending (under review) stores: `AuthController.isStorePending`; their store APIs answer
  `403 store_under_review`, which shows no snackbar. Rules: `.docs/MULTISTORE_CONTEXT.md` §5.1.

## Protected paths — ask before editing

Enforced by `.claude/settings.json`. Use them freely; change them only with the user's explicit
permission, and never through Bash (`sed -i`, `>`, scripts):

- `lib/api/**` — `ApiClient`, `ApiChecker`, `api_response.dart`
- `lib/interface/**` — `RepositoryInterface`
- `lib/theme/**` — light / dark `ThemeData`
- `lib/util/styles.dart` — text styles

## Known quirks — don't "fix" without asking

- `earinig` is a typo in existing folder names (`reports/earinig`, `rental_module/reports/earinig`,
  `service_module/service_report/earinig`); imports depend on it.
- `features/business/` uses `business_repo.dart` / `BusinessRepo` instead of `*_repository` — don't copy it.
- Older features keep `models/` beside `domain/` (addon, advertisement); new code uses `domain/models/`.
- `common/widgets/custom_drop_down_button.dart.dart` has a double extension.
- Language files are out of sync (`en` 2340 keys, `ar`/`bn`/`es` ≈ 2305); a missing key falls back to English.
- `lib/features/home/controllers/my_stores_controller.dart` is an unused duplicate of
  `provider_my_stores_controller.dart`.

## Working rules

- Smallest change that fully solves the task; no unrelated refactors or reformatting.
- Check `git status` before editing and keep changes you didn't make.
- Never commit, push or merge without being asked.
- Run `flutter analyze` on what you changed before reporting, and say what you didn't verify.
