# Fastlane setup guide - Centerpty Flutter apps

This repo now has Fastlane ready for the next app update. Fastlane is the free, open-source tool from the reel: it automates building, signing steps, uploading to TestFlight / Google Play, screenshots, metadata, and version bumps with one command per app.

Nothing was built, uploaded, or submitted to any store when this was set up. Codemagic is untouched. No existing app code, version numbers, or signing were changed - only new setup files were added.

## What was added

For each app (`user-app`, `store-app`, `delivery-app`):

- `fastlane/Fastfile` - the commands (lanes): Android build/upload, iOS build/upload, and a safe build-number bump.
- `fastlane/Appfile` - bundle id / package name (already public in the project files).
- `fastlane/.gitignore` - keeps keys and generated junk out of GitHub.
- `Gemfile` - installs Fastlane with Ruby 3.3+ (3.4 preferred).

At the repo root:

- `.github/workflows/fastlane-manual.yml` - a manual GitHub Actions workflow. It never runs by itself. You press "Run workflow" yourself, and upload is OFF by default (build-only first). This repo is public, so GitHub Actions standard minutes are free for public repositories - this does not use Codemagic minutes.
- `FASTLANE-GUIDE.md` - this file.

## The reel claims, checked

True: Fastlane is free and open-source (MIT license, fastlane/fastlane). One command can build + sign-step + upload. It can automate version/metadata and screenshots.

Limits the reel does not show:

- iOS builds need a Mac (Xcode only runs on macOS). GitHub macOS runners or Codemagic Mac machines do this; a Windows/Linux PC cannot build iOS.
- Signing still needs your real certificates/keys. Fastlane automates using them; it does not create your Apple or Google accounts.
- App Store screenshots with `snapshot` need UI tests running in simulators. That part is NOT set up yet (phase 2 below) - uploading builds works without it.
- "One command" assumes secrets (Play JSON key, keystore, App Store Connect API key) are added once first. That one-time setup is below.

Official docs: https://docs.fastlane.tools - repo: https://github.com/fastlane/fastlane

## STOP - check live build numbers before the next update

Build numbers can never be reused. Always check the live number first in Play Console / App Store Connect for that app, then make the repo match.

Known mismatch to fix first: in this repo `user-app/pubspec.yaml` says `4.0.2+31`, but the live App Store User app is 4.0.2 build 33. Before the next User build: set user-app pubspec to `4.0.2+33`, then bump to `+34` (lane below) or edit manually. Do not upload +32.

`store-app` and `delivery-app` pubspec say `4.1.0+15`, matching their last builds - still re-check the consoles before uploading.

## One-time secret setup (GitHub Actions Android path)

Do this once. Never paste secret values into chat, code, or commits.

In Play Console for EACH app (or one service account used for all three, with access to each app):

1. Play Console > Setup > API access > create/find a service account > create a JSON key (download it - you only get this file once).
2. In the same API access page, grant that service account app access: "View app information and manage releases" for user/store/delivery as needed.
3. On your own computer, turn the JSON file into a GitHub secret value. Easiest: open the JSON file in a text editor, copy ALL of it, and paste it into the secret box (GitHub secrets accept multi-line values).

Android upload keystore (the same `.jks` you sign releases with today):

1. On YOUR Mac/PC terminal, in the folder with your `.jks` file, run:
   `base64 -i your-upload-keystore.jks | pbcopy` (Mac) - this copies the encoded keystore.
   Windows/Linux equivalent: `base64 your-upload-keystore.jks > keystore.b64` then use that text.
2. Paste that as the secret. Keep the original `.jks` file and its passwords backed up in your password manager / Wallet - if the upload keystore is lost, Google Play updates become a long recovery process.

Add these in GitHub: repo > Settings > Secrets and variables > Actions > New repository secret:

| Secret name | What it is |
|---|---|
| `GOOGLE_PLAY_JSON_KEY` | Full contents of the Play service-account JSON file |
| `ANDROID_KEYSTORE_BASE64` | Base64 of your `.jks` upload keystore (step above) |
| `ANDROID_KEY_ALIAS` | The key alias inside the `.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_PASSWORD` | Key password (often same as keystore password) |

These names are per-repo, so the same keystore secrets can be reused for all three apps if they share the upload key. The Play JSON key needs access to each app it uploads to.

iOS secrets (needed only for GitHub iOS upload - Codemagic/local Mac signing works today without them):

| Secret name | What it is |
|---|---|
| `APP_STORE_CONNECT_API_KEY_ID` | App Store Connect > Users and Access > Integrations > App Store Connect API: Key ID |
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID on that same page |
| `APP_STORE_CONNECT_PRIVATE_KEY` | Full contents of the downloaded `.p8` file (one-time download) |

Still needed before the first GitHub-hosted signed iOS upload: importing your distribution certificate + provisioning profile into the runner keychain. That is a separate guided step - ask Wabi when you are ready, or keep using Codemagic/Xcode signing for iOS and only move Android to GitHub Actions first (recommended order).

## Next update - exact steps

### Option A - GitHub Actions (recommended first test: build only)

1. Merge/confirm this setup is on `main` (it is, if you are reading this file in the repo).
2. Fix the build number first (user-app mismatch above). Either edit `pubspec.yaml` version yourself, or on your Mac run the bump lane from step "Option B".
3. GitHub repo > Actions > "Fastlane (manual)" > Run workflow:
   - app: `user-app` (or store/delivery)
   - platform: `android`
   - upload: leave OFF for the first test. This builds the signed AAB and keeps it as a downloadable artifact. No store upload happens.
4. If the build-only run passes, run it again with upload ON. It uploads to Play Internal testing as a DRAFT release. Check it in Play Console > Testing > Internal testing, then promote it yourself when ready. Nothing auto-publishes to production.
5. iOS: same workflow with platform `ios`, upload OFF, is a compile-only test. Signed TestFlight upload from GitHub waits for the iOS signing step above; until then keep iOS releases on Codemagic/your Mac as today.

### Option B - Your own Mac (full control, no CI minutes)

1. Install Ruby (3.3+, 3.4 preferred) without breaking macOS system Ruby: `brew install rbenv && rbenv install 3.4` then `rbenv global 3.4`. (Linux/Windows can do Android only; iOS needs the Mac.)
2. In the app folder: `bundle install`
3. Fix the build number (see STOP above), or run: `bundle exec fastlane bump_build`
4. Android test build: `bundle exec fastlane android build_only`
5. Android upload: set the Play key path once in your terminal, for example:
   `export GOOGLE_PLAY_JSON_KEY_PATH=/path/to/google-play-key.json`
   then `bundle exec fastlane android beta`
   Your `android/key.properties` must point at your real `.jks` (it already does on your build machine - the repo code reads it and falls back to debug signing if missing, so check the AAB is really signed before promoting).
6. iOS TestFlight (Mac with Xcode signing set up for the app):
   `bundle exec fastlane ios beta`
   Fill `fastlane/Appfile` `apple_id` on your Mac copy first, or set the three App Store Connect API key env vars (`APP_STORE_CONNECT_API_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_PRIVATE_KEY` with the `.p8` file contents) and the lane uses the API key instead of Apple-ID login.

### Option C - Keep Codemagic exactly as today

Nothing above changes Codemagic. You can later run the same Fastlane lanes inside Codemagic simply by replacing that workflow's build/upload script steps with `bundle exec fastlane ...` - ask before changing the working Codemagic setup.

## What each lane does

- `bump_build` - reads `pubspec.yaml`, adds +1 to the build number, writes it back, prints old -> new. Optional: `bundle exec fastlane bump_build name:4.0.3` also changes the version name. It does not upload anything.
- `android build_only` - `flutter pub get` + `flutter build appbundle --release`. Output: `build/app/outputs/bundle/release/app-release.aab`.
- `android beta` - build_only, then uploads that AAB to Play Internal testing as a draft release.
- `ios build_only` - `flutter build ios --release --no-codesign` (compile check only).
- `ios beta` - builds the signed IPA with gym (`build_app`) using existing Xcode signing, uploads to TestFlight.

Run all lanes from the app folder (where `pubspec.yaml` is), never from the repo root.

## Phase 2 - not set up yet (on purpose)

- Screenshots (`snapshot`/`capture_screenshots`): needs UI tests in iOS simulators / Android emulators. Uploading/screenshots folder must be created first.
- Store metadata automation (`supply` for Play, `deliver` for App Store): create `fastlane/metadata/...` text files per language, then remove the `skip_upload_metadata: true` lines in the Android lane. Until then, edit release notes/metadata in the consoles (first uploads).
- iOS certificate/profile import into GitHub macOS runners (see secrets section).
- Match (certificate sync via a private Git repo): only if the team grows; one developer does not need it today, and it must never use this public repo for certificates.

## Safety rules

- Never commit: `.jks`, `.p12`, `.mobileprovision`, `.p8`, `google-play-key.json`, `key.properties`, `.env`. `fastlane/.gitignore` already ignores these names - do not remove those lines.
- This repo is public (made public for Agent 1 access). Secrets live ONLY in GitHub Secrets or your own machine. Appfile bundle ids/package names are public already; `apple_id` is left as a placeholder for that reason.
- First upload for each app: build-only run first, then draft/internal upload, check in the console, promote manually.
- Keep one backup of the Android upload keystore + passwords and the Play JSON key outside GitHub (password manager/Wallet + your own drive). Losing the upload key is the hard-to-fix mistake.
- To undo this setup: revert the single "Add Fastlane setup" commit. No app code depends on it.

## Troubleshooting (plain answers)

- "GOOGLE_PLAY_JSON_KEY_PATH is not set" / workflow says a secret is missing: that secret name is not added in Settings > Secrets > Actions yet, or the JSON was pasted half. Re-copy the full JSON file contents.
- Play upload permission error: grant the service account "View app information and manage releases" for THAT app in API access, and wait a few minutes - Google can take a little while to apply it.
- AAB signed wrong / Play rejects: run `android build_only` on your Mac where `android/key.properties` is correct and compare; in GitHub Actions the workflow writes key.properties from secrets into the temp keystore - check the secret names above, especially `ANDROID_KEY_ALIAS`.
- iOS beta fails at signing on GitHub: expected until the certificate/profile import step is done. Use Codemagic or your Mac for iOS today; Android GitHub path is ready now.
- Ruby version error: fastlane needs Ruby 3.3+. On Mac use rbenv (Option B); GitHub workflow already installs Ruby 3.4.
- Build number rejected ("already used"): you reused a number. Check the console's latest build, update pubspec above it, rebuild. Never decrement.
