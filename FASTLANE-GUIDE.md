# Fastlane + GitHub setup guide — Centerpty next update (step by step)

For: **User app, Store app, Delivery app + React website**
Repos: `tjs16/centerpty-v43-apps` (all 3 Flutter apps) and
`Center507/CenterPTY-React-v4.3-ongoing` (React website)

Fastlane gives you one command per app: build → sign with your real
certificate → upload. GitHub runs it for you, so you do not need a Mac
for Android, and you do not spend Codemagic minutes for Android.
Nothing auto-publishes to the public store — uploads go to a safe
test place first (Play **Internal draft**, TestFlight), and **you**
press promote/submit yourself.

**Never paste any secret, password, `.p8`, JSON key or certificate
into chat, email, or code.** Secrets go only in GitHub
Settings → Secrets, or your own Wallet/password manager.

---

## 0. What is already ready, and the one warning first

Already in GitHub (verified, nothing built or uploaded yet):

| App | Folder | Android package / iOS bundle id | Repo version now |
|---|---|---|---|
| User app | `user-app` | `com.centerpty.userapp` | `4.0.2+31` ⚠️ see below |
| Store app | `store-app` | `com.centerpty.store` | `4.1.0+15` |
| Delivery app | `delivery-app` | `com.centerpty.delivery` | `4.1.0+15` |

- Android lanes per app: `build_only` (build only) and `beta`
  (build + upload to Play Internal as **draft**).
- iOS lanes per app: `build_only` (compile check, no signing) and
  `beta` (signed build + TestFlight upload — needs Part A4 + A5
  finished first, see the honest status box in A5).
- React: separate manual workflow **React build (manual)** —
  build only, downloads as an artifact, **never deploys**.
  Fastlane is only for phone apps, it cannot build a website.

⚠️ **STOP — build numbers can never be reused.** Before the first
new build, check the live build number in Play Console / App Store
Connect for that app.
Known mismatch: repo User app says `4.0.2+31`, but live App Store
User app is build **33**. So for User app first: change pubspec to
`4.0.2+33`, then bump to `+34`. Do **not** upload `+31` or `+32`.
Store/Delivery repo `+15` matched the last builds — still re-check
the consoles before uploading. (On your Mac, per app folder:
`bundle exec fastlane bump_build` adds +1 safely.)

---

## PART A — Sign-in and certificates (one time only)

### A1. Where GitHub secrets live (same place for everything below)

1. Open the repo on GitHub: **tjs16/centerpty-v43-apps**
2. Top menu: **Settings**
3. Left menu: **Secrets and variables → Actions**
4. **Secrets** tab → **New repository secret**
5. Name: type the exact name below (no spaces). Value: paste.
   Click **Add secret**. Repeat for each name.

Secret names are case-sensitive. One set serves all 3 apps
(the Play JSON key must have access to all 3 apps, see A2).

### A2. Google Play sign-in — service account JSON key

This is how GitHub signs in to Play Console for you. No password
is stored.

1. Go to **play.google.com/console** and sign in with the Google
   account that owns your Play developer account.
2. Left menu: **Setup → API access**.
3. If you have never created one: click **Create service account**.
   This opens Google Cloud Console in a new tab:
   - **IAM & Admin → Service Accounts → Create service account**
   - Name: `fastlane-play` (Service account ID will fill itself)
   - Click **Create and continue**, then **Done**
     (do not add any Google Cloud role — Play access is given
     in Play Console next).
4. Go back to Play Console **Setup → API access**. Wait a few
   minutes until the new service account email (ends with
   `iam.gserviceaccount.com`) appears in the list.
5. Click that service account → **Grant access**.
   Do this **once per app** (User, Store, Delivery):
   - App permissions → pick the app
   - Role: **View app information and manage releases**
   - **Invite user** / Save
6. Back in Google Cloud Console → your service account →
   **Keys** tab → **Add Key → Create new key → JSON → Create**.
   A `.json` file downloads — **this download happens only once.**
   Save that file in a safe place (your own drive/Wallet backup).
7. Open the JSON file in a text editor, copy **all** of it.
8. GitHub (A1) → secret name **`GOOGLE_PLAY_JSON_KEY`** → paste
   the whole JSON → Add secret. No extra quotes around it.

If you already made a Play service account before, reuse it —
just make sure it has access to all 3 apps (step 5) and the JSON
key (step 6).

### A3. Android certificate — reuse your existing keystore (do NOT make a new one)

Play will reject a new upload key unless you go through Google's
long upload-key reset. So reuse the **same** `.jks` upload
keystore your current Play builds are signed with (the one on
your laptop / in Codemagic today).

Check you have the right file (on your own computer):
1. Play Console → app → **Setup → App signing**.
   Copy the **Upload key certificate → SHA-1 fingerprint**.
2. In the folder with your `.jks`, run in Terminal / Command Prompt:
   ```
   keytool -list -v -keystore your-upload-keystore.jks
   ```
   Enter the keystore password (on your own machine only).
   The **SHA1** shown for your alias must match the Upload key
   SHA-1 from step 1. (It will *not* match the "App signing key"
   SHA-1 — Google holds that one, that is normal.)

Encode the keystore as one line of text (this text is safe to
put in a GitHub Secret, the file itself never goes to GitHub):
- **Mac:** `base64 -i your-upload-keystore.jks | tr -d '\n' | pbcopy`
  (now pasted with ⌘V)
- **Linux:** `base64 -w0 your-upload-keystore.jks > keystore.b64`
  then copy the text inside that file
- **Windows (PowerShell):**
  `[Convert]::ToBase64String([IO.File]::ReadAllBytes("your-upload-keystore.jks")) | Set-Clipboard`

Then add these 4 secrets (A1), values from your own backup /
Wallet item **"Centerpty JKS signing"** — never from chat:

| Secret name | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | the one-line base64 from above |
| `ANDROID_KEY_ALIAS` | the alias name inside the `.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | keystore password |
| `ANDROID_KEY_PASSWORD` | key password (often same as above) |

Keep the original `.jks` file + both passwords backed up in two
safe places. Losing the upload key is the one hard-to-fix mistake.

> How it works in the run: GitHub decodes the base64 into a
> temporary file on the runner, writes `key.properties` there,
> builds, and deletes everything when the run ends. The keystore
> is never committed to the repo.

### A4. Apple sign-in — App Store Connect API key (for TestFlight upload)

This replaces Apple ID password + 2FA login. GitHub signs in
with this API key instead. You must be Account Holder/Admin of
the Apple Developer team to create it.

1. Go to **appstoreconnect.apple.com**, sign in with your Apple ID.
2. Top menu: **Users and Access** → **Integrations** tab →
   **App Store Connect API**.
3. **Generate API Key** (or +):
   - Name: `Fastlane GitHub`
   - Role: **App Manager** (enough to upload builds; Admin also works)
   - Click **Generate**.
4. On that page copy two things now:
   - **Key ID** (short code, e.g. `ABC1234XYZ`)
   - **Issuer ID** (long code shown at the top of the Integrations page)
5. Click **Download** on your new key — you get one `.p8` file.
   Save it safely. Open it in a text editor: it starts with
   `-----BEGIN PRIVATE KEY-----`.
6. Add 3 GitHub secrets (A1):

| Secret name | Value |
|---|---|
| `APP_STORE_CONNECT_API_KEY_ID` | Key ID from step 4 |
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID from step 4 |
| `APP_STORE_CONNECT_PRIVATE_KEY` | **whole contents** of the `.p8` file |

The same 3 secrets work for User, Store and Delivery (same
Apple account). Nothing here is needed for Android or React.

### A5. iOS certificate + provisioning profile — READ THIS STATUS BOX

An empty GitHub Mac runner has **none** of your iOS certificates.
Today your iOS builds sign fine through **Codemagic / your Mac** —
that path is untouched and still works. A signed GitHub iOS
upload needs one of these two certificate methods set up first:

**Status today:** the Android auto-upload path is fully ready
once A1–A3 are done. For iOS, the workflow already checks the
A4 API-key secrets and the Fastlane lane now stops immediately
with a clear message if sign-in is missing (no hanging login
prompt). What is **not** added yet is the certificate storage
step (Match lane or manual import into the runner). Do not run
GitHub iOS with upload ON until that step is added — ask Wabi
to add it, then do the certificate steps below. Until then use
Codemagic/Xcode for iOS TestFlight, exactly as today.

**Method 1 — Fastlane Match (recommended when you move iOS to GitHub):**
1. Create a **new private** GitHub repo, e.g.
   `Center507/centerpty-ios-certs`. Never use the public apps repo
   for certificates.
2. Choose a strong Match password yourself; save it in Wallet.
3. On your Mac, once the Match lane is added in the apps repo:
   `bundle exec fastlane ios match_appstore`
   Match creates/renews the Apple Distribution certificate +
   App Store provisioning profile for all 3 bundle IDs using the
   A4 API key, and stores them encrypted in that private repo.
4. Add secrets: `MATCH_GIT_URL` (private certs repo URL),
   `MATCH_PASSWORD` (your Match password), `MATCH_KEYCHAIN_NAME`
   + `MATCH_KEYCHAIN_PASSWORD` (any new passwords you choose for
   the runner's temporary keychain — make fresh ones, do not
   reuse your Mac password).
5. Later runs use the certificate automatically. No `.p12` files
   to handle by hand.

**Method 2 — Manual import (only if you prefer files):**
1. On the Mac that built your current iOS apps, open
   **Keychain Access** → find your **Apple Distribution**
   certificate (with private key) → right-click → Export →
   save as `.p12` with a password you choose. Save that password.
2. On **developer.apple.com → Certificates, Identifiers & Profiles
   → Profiles**, create one **App Store Connect** profile for
   EACH bundle ID (`com.centerpty.userapp`, `com.centerpty.store`,
   `com.centerpty.delivery`), select the Distribution certificate,
   download each `.mobileprovision`.
3. Base64-encode (same commands as A3) and add per-app secrets,
   e.g. `IOS_USER_DIST_CERT_BASE64`,
   `IOS_USER_DIST_CERT_PASSWORD`,
   `IOS_USER_PROVISIONING_PROFILE_BASE64` — and repeat with
   `IOS_STORE_…` / `IOS_DELIVERY_…` (profiles differ per app;
   the one Distribution certificate can be shared).
4. The import-into-runner step must be added to the workflow
   before the first signed run (same "ask Wabi" step as Match).

Screenshots/metadata automation (`snapshot`, `deliver`, `supply`)
are still **not** set up — store text and screenshots are edited
in the consoles for now. Uploading builds does not need them.

---

## PART B — React website (no Fastlane, no secrets)

Fastlane cannot build websites. The React repo
**Center507/CenterPTY-React-v4.3-ongoing** has its own manual
workflow instead. Its 3 settings are **public** values baked
into the website JavaScript, so they go in **Variables**, not
Secrets (no certificate, no sign-in key needed).

1. Open **Center507/CenterPTY-React-v4.3-ongoing** on GitHub →
   **Settings → Secrets and variables → Actions → Variables tab**
   → **New repository variable** (×3):
   - `NEXT_PUBLIC_BASE_URL` — copy the **exact value** from the
     `.env` used to build your current live React site (the dash
     API address). Do not guess a new one for the first test.
   - `NEXT_CLIENT_HOST_URL` — exact value from that same `.env` line.
   - `NEXT_PUBLIC_SITE_VERSION` — exact value from that same `.env`
     line (site version label).
   Copying the working live values is the safe first step. If
   `NEXT_PUBLIC_BASE_URL` is empty, the build still runs but the
   built site cannot reach dash (workflow warns you).
2. **Actions** tab → **React build (manual)** → **Run workflow**.
3. When green, download artifact **`centerpty-react-build`** from
   the run page to check the output.
4. Deploying that artifact to a server is a **separate approved
   step** (backup → swap → verify) — this workflow never deploys,
   and nothing on centerpty.com changes from a build run alone.

---

## PART C — Run your next update (exact click-by-click)

### C0. Before every run (all apps)
1. Check live build number: Play Console / App Store Connect →
   the app → latest build. Repo pubspec `+N` must be **higher**.
2. Fix User app first time: pubspec `4.0.2+31` → `4.0.2+33`,
   then bump to `+34` (console check, then edit or
   `bundle exec fastlane bump_build` on your Mac).
3. Push your code changes to `main`. Nothing runs by itself.

### C1. Android — first test (build only, no upload)
For each app, repeat:
1. GitHub repo **tjs16/centerpty-v43-apps** → **Actions** tab →
   **Fastlane (manual)** → **Run workflow**
2. `app` = `user-app` (then again `store-app`, `delivery-app`)
3. `platform` = `android`
4. `upload` = **leave OFF** → Run
5. Green run = signed AAB built; download artifact
   `user-app-android-aab` etc. from the run page if you want to inspect it.
No store was touched.

### C2. Android — auto-upload to Play Console (Internal draft)
Same run as C1, but `upload` = **ON**.
1. It rebuilds the signed AAB and uploads to
   **Play Console → Testing → Internal testing** as a **draft**
   release. Nobody sees it yet.
2. Open Play Console → app → Testing → Internal testing →
   open the draft → check release notes → **Promote** /
   **Start rollout to Internal** yourself when ready.
3. Production release stays manual in Play Console, as today.
Nothing auto-publishes live.

### C3. iOS — TestFlight
- **Today (recommended):** keep using Codemagic / your Mac exactly
  as now. GitHub iOS with `upload` OFF is only a compile check.
- **After A4 + A5 are finished and the Match/import lane is added:**
  same Fastlane (manual) run with `platform` = `ios`,
  `upload` = ON → signed IPA uploads to **TestFlight** →
  in App Store Connect → TestFlight → wait for processing →
  add to a test group / submit for App Review **yourself**.
  TestFlight upload never submits for review by itself.

### C4. React — build check
Actions → **React build (manual)** → Run workflow → download
`centerpty-react-build` artifact → deploy only in a separate
approved step (Part B step 4).

### C5. On your own Mac instead (optional, same lanes)
1. Install Ruby 3.3+ (3.4 preferred): `brew install rbenv && rbenv install 3.4 && rbenv global 3.4`
2. Per app folder: `bundle install`
3. `bundle exec fastlane bump_build` (after console check)
4. Android: `bundle exec fastlane android build_only`, then
   `export GOOGLE_PLAY_JSON_KEY_PATH=/path/to/key.json` and
   `bundle exec fastlane android beta`
5. iOS (Mac only, after A4/A5): `bundle exec fastlane ios beta`
   Run lanes from the app folder (where `pubspec.yaml` is),
   never from the repo root.

---

## PART D — Troubleshooting (plain answers)

- **"Missing GitHub secret(s): …"** — that exact name is not in
  Settings → Secrets and variables → Actions → Secrets yet, or
  it was pasted half. Re-copy the full value. Names are exact.
- **Play upload permission error** — grant the service account
  "View app information and manage releases" **for that app**
  (A2 step 5), then wait a few minutes and re-run.
- **Play rejects the AAB / wrong signing** — wrong upload
  keystore. Re-check A3: the `.jks` SHA-1 must match Play
  Console → App signing → **Upload key** SHA-1. Check
  `ANDROID_KEY_ALIAS` spelling.
- **"GOOGLE_PLAY_JSON_KEY_PATH is not set" (local Mac)** — export
  the path first (C5 step 4). In GitHub Actions this is automatic.
- **iOS upload run fails asking for sign-in / certificates** —
  expected until A4 + A5 are done. Use Codemagic for iOS today;
  the lane now stops fast with this message instead of hanging.
- **Build number rejected ("already used")** — you reused a
  number. Check the console's latest build, raise pubspec `+N`
  above it, rebuild. Never go backwards.
- **React build runs but site cannot reach dash** — Variables
  from Part B are empty/wrong. Copy the exact live `.env` values.
- **Run stuck / red immediately at 0s** — usually a workflow
  file problem, not your app. Screenshot the run page and share
  it in chat (no secret values in the screenshot).

## Safety rules (keep these always)

- Never commit or share: `.jks`, `.p12`, `.mobileprovision`,
  `.p8`, `google-play-key.json`, `key.properties`, `.env`.
  `fastlane/.gitignore` already blocks these names — keep it.
- This apps repo is public (for Agent 1 access). Secrets live
  **only** in GitHub Secrets. Certificates, if Match is used,
  live only in a **separate private** certs repo.
- First run per app: build-only (upload OFF) → then draft
  upload → check the console → promote yourself.
- Keep backups: upload `.jks` + passwords, Play JSON key, `.p8`
  file — in your Wallet/password manager and your own drive.
- Codemagic is untouched by all of this. You can switch an app
  back to Codemagic any time; nothing here locks you in.
- To undo this setup: revert the Fastlane setup commit(s) in
  GitHub. No app code depends on it.

Official docs: https://docs.fastlane.tools
Fastlane source (MIT): https://github.com/fastlane/fastlane
