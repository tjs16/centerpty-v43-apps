REVIEW BUILD - dash.centerpty.com
This ZIP is pointed at https://dash.centerpty.com (API baseUrl in lib/util/app_constants.dart), per owner instruction for review. Languages offered: English/Spanish only (Arabic/Bengali entries removed from the language list; their json files remain unused in assets/language/).
Extract into a NEW folder, e.g. C:\Users\Ahir\Downloads\centerpty-delivery-test43 - do not overwrite old delivery folders.

Source: workspace fix43/delivery-app @ 048c5d0 (Centerpty 4.3 prep), pubspec version 4.0.4+14, package com.centerpty.delivery.

LOGO FIX (user supplied 12 Dec 2026):
- Launcher icon = scooter logo WITH "CENTER PTY DELIVERY" name: all Android mipmaps + full iOS AppIcon set, and in-app assets/image/logo.png (1000x1000). Source was a JPEG with white background (no transparency): kept white background, artwork padded to ~84% of frame so the name is not clipped by round/squircle masks. Small sizes (e.g. 48px) will make the name tiny; the scooter stays readable.
- Notification icon = same scooter WITHOUT name: android drawable/notification_icon.png (273x279). JPEG white background converted to transparency (white-to-alpha, original colours kept) because Android notification icons need a transparent background - same treatment as the store test build. Android may tint it to a white silhouette on device; please check on phone.
- Splash = WITH-name logo centred on white: Android drawable-nodpi/launch_image.png (720x1280, launch_background layer already white/centred, unchanged) and iOS LaunchImage set. Note: styles.xml NormalTheme windowBackground stays #2554C7, the shared Centerpty app colour also kept in the user/store test builds - that is the brief window colour behind the first Flutter frame, not the splash image.

NOTIFICATION SOUND (unchanged, per user: keep all 3 app rings separate as-is):
- In-app alert sound assets/notification.mp3 kept EXACTLY as in the source (sha256 39076f40ab9428ba090d8c27b4bc595168e70d746eac9ba62a3699154339d732, ~3.4s). No unification in this build.
- System/FCM sound android res/raw/notification.wav (sha256 e3e7b32ecf00872fa5da29d94b5738aaf9890981e39f640e083db9a522d961a6) was already byte-identical to the user and store apps - also unchanged.

EXCLUDED from this ZIP: .env* files, key.properties, *.jks/*.keystore signing files, build/, .dart_tool/, .git/, temp files. Supply signing on your laptop / Codemagic - never from this ZIP.

NOT BUILD-VERIFIED: flutter analyze / flutter build were NOT run by the preparer. First compile happens on your laptop (flutter pub get, then Run). Test against test.centerpty.com only; that test clone holds copied live data - protect/remove it after testing, and do not send real SMS/payments from it.
