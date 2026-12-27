# Centerpty v4.3 — private apps backup

One private repository holding the working v4.3 apps for Centerpty (Panama).
Snapshot taken 2026-12-27 (America/Panama).

## Contents and provenance

| Folder | App | Source repository | Branch | Commit | Notes |
|---|---|---|---|---|---|
| `react-website/` | React (Next.js) user website, centerpty.com | `tjs16/React-v4.3` | `react-4.3-ongoing-test` | `52ba1e4` | Working tree exported as tracked files only (no `node_modules`, no `.next`). Live production build at snapshot time was BUILD_ID `qb8GWm3EKEx3MU6a_krNZ`; this source HEAD is newer (sitemap expansion on top). |
| `user-app/` | Flutter user app | `Centerpty/centerpty-userapp` | `main` | `c2af32e` | pubspec version `4.0.2+31`. Latest pushed working line (Codemagic iOS build 31 workflow, shop photo tap fix, 2026-12-21). |
| `store-app/` | Flutter store (vendor) app | `Centerpty/store-app` | `main` | `dcd1f56` | pubspec version `4.1.0+15`. Includes order-ring self-stop cap (`orderRingMaxDuration`) and 2026-12-19 blue notification bars. |
| `delivery-app/` | Flutter delivery app | `Centerpty/delivery-app` | `main` | `0bac95c` | pubspec version `4.1.0+15`. Includes order-ring self-stop cap and 2026-12-19 blue notification bars. |
| `admin-panel/` | Laravel admin panel, dash.centerpty.com | live server copy (pending) | — | — | Added in a follow-up commit from the live `dash.centerpty.com` v4.3 files. The older GitHub copy (`tjs16/centerpty-admin-panel` @ `8927186`, 2026-09-07) predates the live v4.3 panel and is not used here. `.env` and uploaded media are excluded from the copy; `.env.example` is kept. |

## Exclusions

- Dependency/build folders: `node_modules/`, `.next/`, `.dart_tool/`, `build/`, `Pods/`.
- Secrets: `.env` files, `android/key.properties`, signing keystores (`.jks`/`.keystore`) and
  Apple signing assets are never committed. `key.properties.example` files from the sources are kept.
- `google-services.json` files are included as tracked in the source repositories (Firebase
  project config, already present in the private source repos).
- Local uncommitted edits found in the older `fix43/` working trees on the build computer
  (order-ring cap, 2026-12-13) are already contained in the `store-app`/`delivery-app`
  `main` snapshots above, so they are not overlaid.

## Restore notes

- React: `yarn install`, then `yarn build` / `yarn start` (see `react-website/package.json` and `deploy.sh`).
- Flutter apps: `flutter pub get` with the SDK versions in each `pubspec.yaml`; signing
  (`key.properties`) must be recreated locally from `key.properties.example`.
- Admin panel: copy `.env.example` to `.env` with live credentials, then `composer install`
  (see `admin-panel/` once added).
