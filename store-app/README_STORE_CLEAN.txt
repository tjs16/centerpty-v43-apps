REVIEW BUILD - dash.centerpty.com
See README_TEST43.txt (added). API baseUrl in this ZIP is https://dash.centerpty.com (was https://dash.centerpty.com in the source ZIP). Languages trimmed to English/Spanish only.

==== original README below ====

CENTERPTY STORE APP - CLEAN 4.3 TEST ZIP (necessary changes only, no custom features)

Source: Centerpty/store-app branch v4.3-upgrade @ 5cf675f52e9fc3015ca3f3df417c7ea31efe54e3
(previous prep commit bff1c192b80e4bb26b639a97314869cd8d6546dc + logo/color commit above)
Version: 4.0.4+15   Package: com.centerpty.store

INCLUDED (already pushed to GitHub v4.3-upgrade):
- Full "CENTER PTY / STORE" shop+bag logo as launcher icon: all Android mipmaps + full iOS AppIcon set (split spelling CENTER PTY kept exactly as supplied).
- Same full logo as the in-app store logo (assets/image/logo.png, same 1024x500 canvas, contained on white) replacing the old black logo.
- Cropped no-text shop+bag artwork as the notification icon: same drawable/notification_icon.png (273x279, transparent RGBA), default_notification_icon meta unchanged. Android may tint it to a white silhouette on device - please check.
- Common approved splash (unchanged), white launch backgrounds/colors, iOS display name "Centerpty Vendor", own package/API/config, Spanish string fixes from earlier prep.
NOTE: at the smallest icon sizes (48px Android / 29px iOS) the STORE wordmark will be tiny/illegible; the shop+bag graphic stays readable. CENTER PTY reads at larger sizes.
APP COLOR (4.0.1 blue, same for all three Centerpty apps):
- 4.0.1 findings: user app (v4.0.1-upgrade @0b1c58d) light() default primary #2554C7, dark() default primary #4B79E8, and main.dart calls light()/dark() with no override. Store 4.0.1 (@dad4e9c) and delivery 4.0.1 (@9a7c899) instead had primaryColor #174CAA in both modes with green colorScheme secondary (#2A9849 light / #54B46B dark).
- Applied here (canonical = user-app 4.0.1): light-theme primary slots #2554C7, dark-theme primary slots #4B79E8, Android values/styles.xml NormalTheme windowBackground #2554C7. Old v4.3 blues (#020C6A light / #0095E0 dark) removed from all primary slots. Splash images/backgrounds and non-primary vendor colors unchanged.

EXCLUDED from this ZIP: .env* files, key.properties, *.jks/*.keystore signing files, build/, .dart_tool/, temp files. Signing secrets must be supplied on your PC/Codemagic, never from this ZIP.

IMPORTANT: flutter analyze / flutter build were NOT run on the preparer computer. First compile happens on your laptop.

PENDING ITEMS:
- First run on phone (SM-A127M): unzip to a NEW folder (e.g. centerpty-store-clean43), open in a NEW Android Studio window, terminal: flutter pub get (if 'flutter' is not recognized use C:\Users\Ahir\develop\flutter\bin\flutter.bat pub get), select the phone, Run, test slowly.
- Maps key: verify restriction for com.centerpty.store with the correct signing SHA-1 (do not copy another app's key blindly).
- Assetlinks: add SHA-256 fingerprint from Play signing / Codemagic keystore when available.
- Codemagic: confirm this branch builds with key.properties signing secrets configured.
- iOS Icon-App-*.png orphans: kept (regenerated from the new logo) - delete-vs-keep decision still open.
- Version bump 4.0.4+15 -> 4.1.0 only after a first successful phone run.
- Optional: Sentry parity needs its own project/DSN if wanted; grid/list behaviour decision after the clean user-app baseline.

ICON UPDATE 918d1a8: Store launcher icon shrunk - logo at 80% centered on white (padding added), Android mipmaps + iOS AppIcon. Notification icon, in-app logo and splash unchanged. Rebuild in a NEW folder; do not overwrite your running store project.
