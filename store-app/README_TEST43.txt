Centerpty Vendor (store) app 4.3 - REVIEW build for dash.centerpty.com
=====================================================================

EXTRACT TO A NEW FOLDER - do NOT overwrite your current build:
  C:\Users\Ahir\Downloads\centerpty-store-test43
(not centerpty-store-v43, which is the live-dash build stuck on new home)

Then: open that folder in Android Studio (new window), Alt+F12, run
  C:\Users\Ahir\develop\flutter\bin\flutter.bat pub get
wait for "Got dependencies!", select SM-A127M, click green Run, then log in as a vendor.

WHAT CHANGED vs centerpty-store-v43-CLEAN-necessary-only-ICONPADDED.zip (A1487191, commit 918d1a88):
  1. lib/util/app_constants.dart: baseUrl https://dash.centerpty.com -> https://test.centerpty.com
  2. Languages: removed Arabic and Bengali from AppConstants.languages - picker now English + Spanish only (test backend config also sends en/es only)
  3. Added this README_TEST43.txt and a TEST banner on README_STORE_CLEAN.txt
Everything else identical: padded launcher icon (80% logo), cropped notification icon, 4.0.1 blue, com.centerpty.store, version 4.0.4+15, splash.

WHAT TO TEST on test backend:
  - Vendor login, then new home: my-stores / analytics / profile endpoints exist on test (live 4.0.1 returns 404 there, which left the home shimmering forever)
  - Language screen: only English / Spanish

WARNING: test.centerpty.com is a copy of live data for practice. Do not make real payments or real SMS from it.
Main dash (dash.centerpty.com) is untouched by this ZIP.
