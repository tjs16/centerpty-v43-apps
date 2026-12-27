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
| `admin-panel/` | Laravel admin panel, dash.centerpty.com | live server working tree `/www/wwwroot/centerpty/centerpty-6ammart-laravel-admin` | `stable` + working tree | `8927186` + live changes | Snapshot taken 2026-12-27 (America/Panama) directly from the live dash server files (9,203 files, 178 MB unpacked; 9,174 committed after ignores). Server archive `dash-v43-20261227.tar.gz` (87,860,978 bytes, sha256 `16b427529986fc3c9784a245fa84ffdc25acec3622e85034b97f35422a2ca966`) was verified identical after transfer. The live tree carries extensive uncommitted v4.3 changes on top of server HEAD `8927186` (5,828 tracked files changed vs HEAD), so this is a working-tree snapshot, not `git archive HEAD`. Excluded: `.git/`, `.env` and its backups, `vendor/` (335 MB; reinstall via `composer install` from the kept `composer.lock`), `storage/app/` uploads (390 MB), `storage/logs/`, framework cache/sessions/views, `storage/debugbar/`, oauth key files, `bootstrap/cache/`, the `public/storage` symlink, `postman/` API collections and stray zero-byte root files. `.env.example` is kept. The older GitHub copy (`tjs16/centerpty-admin-panel` @ `8927186`, 2026-09-07) matches only the server repo HEAD and predates the live v4.3 working-tree changes, so it is not used here. |

## Exclusions

- Dependency/build folders: `node_modules/`, `.next/`, `.dart_tool/`, `build/`, `Pods/`.
- Secrets: `.env` files, `android/key.properties`, signing keystores (`.jks`/`.keystore`) and
  Apple signing assets are never committed. `key.properties.example` files from the sources are kept.
- `google-services.json` files are included as tracked in the source repositories (Firebase
  project config, already present in the private source repos).
- Admin panel live snapshot: `vendor/`, `storage/app/` uploaded media, logs/caches, compiled
  `bootstrap/cache/` config and oauth keys are excluded (see the `admin-panel/` row above).
- Local uncommitted edits found in the older `fix43/` working trees on the build computer
  (order-ring cap, 2026-12-13) are already contained in the `store-app`/`delivery-app`
  `main` snapshots above, so they are not overlaid.

## Restore notes

- React: `yarn install`, then `yarn build` / `yarn start` (see `react-website/package.json` and `deploy.sh`).
- Flutter apps: `flutter pub get` with the SDK versions in each `pubspec.yaml`; signing
  (`key.properties`) must be recreated locally from `key.properties.example`.
- Admin panel: copy `.env.example` to `.env` with live credentials, then `composer install`
  (see `admin-panel/composer.json`), regenerate Passport oauth keys
  (`php artisan passport:install`), and run `php artisan storage:link`.
