#!/bin/sh
cat <<'EOF'

================================================================================
  MORE FROM SAME VENDOR
================================================================================

WHAT THE FEATURE DOES
  The store page has a "More from same Vendor >" link under the store address.
  Tapping it opens a bottom sheet showing the vendor (photo, name, phone, email,
  address) and the vendor's other stores in the module the customer is browsing.
  The open store is marked with a green border and a check mark. Tapping another
  store opens that store.

  API: GET /api/v1/stores/vendor-stores?vendor_id={id}
  It loads as soon as the store page opens, so the sheet opens instantly.
  The link only appears when the vendor has more than one store.

--------------------------------------------------------------------------------
STEPS, IN THE ORDER THE CODE WAS BUILT
--------------------------------------------------------------------------------

STEP 1 - API address
  File: lib/util/app_constants.dart
  + vendorStoresUri = '/api/v1/stores/vendor-stores'
    Every API path lives here, so the repository reads it from here.

STEP 2 - Model (new file)
  File: lib/features/store/domain/models/vendor_stores_model.dart
  + class VendorStoresModel  -> the whole API answer
      vendor    the vendor profile (VendorProfile)
      stores    the vendor's stores, using the app's existing Store class.
                The API sends stores in the same shape as every other store
                list, so Store.fromJson reads them with no new code.
      fromJson  reads 'vendor' only if it is an object and 'stores' only if it
                is a list, so an odd response gives empty fields, not a crash.
      toJson    writes it back out (every model in the project has one).
  + class VendorProfile  -> the vendor at the top of the sheet
      fields    id, name, phone, email, address, imageFullUrl
      fromJson  id uses int.tryParse, so 5 and "5" both work.
                image_full_url can be null; the sheet then shows an icon.
      toJson    writes it back out.

STEP 3 - Repository interface + repository
  Files: lib/features/store/domain/repositories/store_repository_interface.dart
         lib/features/store/domain/repositories/store_repository.dart
  + Interface: Future<VendorStoresModel?> getVendorStores(int vendorId);
  + Repository: getVendorStores(vendorId) - the only place that calls the server.
      1. apiClient.getData('vendorStoresUri?vendor_id=<id>')
      2. moduleScoped: true -> if the user switches module mid-request, the old
         answer is thrown away (the list depends on the module).
      3. Module, zone and location headers are already added by ApiClient.
      4. Status 200 -> VendorStoresModel.fromJson(body), otherwise null.

STEP 4 - Service interface + service
  Files: lib/features/store/domain/services/store_service_interface.dart
         lib/features/store/domain/services/store_service.dart
  + Interface: Future<VendorStoresModel?> getVendorStores(int vendorId);
  + Service: getVendorStores(vendorId) passes the call to the repository.
    No business rule here; it exists because the layering is
    controller -> service -> repository and no layer may skip one.

STEP 5 - Controller
  File: lib/features/store/controllers/store_controller.dart
  + _vendorStores (private) and getter vendorStores
      The UI reads it; only the controller writes it.
  + getVendorStores(int vendorId)
      1. Clears the old list, so the previous store's vendor list never
         shows on the new store.
      2. Asks the service for this vendor's stores and waits.
      3. When the answer arrives, checks the open store still belongs to
         this vendor (_store?.vendorId == vendorId). If the user already
         moved to another store, the answer is old, so it is dropped.
      4. Otherwise saves it and calls update(), which redraws the screen.
         That is what makes the link appear.

STEP 6 - Load it when the store page opens
  File: lib/features/store/screens/store_screen.dart -> initDataCall()
  + After getStoreDetails finishes, read store.vendorId. If not null, call
    StoreController.getVendorStores(vendorId). It waits for the details
    because the vendor id comes from them. Not awaited, so the rest of the
    page keeps loading at the same time.

STEP 7 - The link
  File: lib/features/store/screens/store_screen.dart -> _MobileStoreOverview
  + Shown only when the loaded list has MORE THAN ONE store. If the vendor
    has only this store, or the call failed, the link stays hidden.
  + Text: 'more_from_same_vendor'.tr + ' >' (follows the app language).
  + Tap -> VendorStoresBottomSheet.show(context, currentStoreId: store.id)
    The open store's id is passed so the sheet knows which store to mark.
  + Import for the new sheet file.

STEP 8 - Bottom sheet (new file)
  File: lib/features/store/widgets/vendor_stores_bottom_sheet.dart

  VendorStoresBottomSheet (public, the sheet)
    currentStoreId  the store the user is on.
    show(...)       opens the sheet with showModalBottomSheet.
                    isScrollControlled lets it grow tall; a transparent
                    background lets the rounded top corners show.
    _openStore(store)
                    1. closes the sheet
                    2. if it is the store already open -> stop
                    3. otherwise Get.offNamed(store route). This REPLACES the
                       current store page instead of stacking a new one, because
                       store pages share one controller holding one store; a
                       stacked page would show the wrong store on back.
    build(...)      rounded container, max 85% of screen height.
                    GetBuilder<StoreController> reads the preloaded vendorStores.
                    Close button top right -> vendor header -> grey box with
                    title 'more_store_from_this_vendor'.tr and one tile per store.
                    Scrolls when there are many stores.

  _VendorHeader (private, vendor block)
    Round photo (Images.guestIcon fallback), bold name.
    Phone | email on one line; empty values skipped, so no stray separator.
    Address on up to 2 lines, hidden when empty.

  _VendorStoreTile (private, one store row)
    Logo, name, then: rating | bike icon + delivery time (distance).
    Distance uses DistanceConverter.labelFromKilometres (lib/helper/distance_converter.dart):
    takes the API's distance_km and shows it in the platform's unit (km or mi)
    with 1 decimal, e.g. (3.2 km). No distance -> only delivery time shows.
    Module badge on the right (e.g. "Food"): store.moduleType translated.
    Selected: green border + green check circle on the top-right corner
    (Stack with Clip.none lets the check hang outside the tile).
    Tap -> calls the sheet's _openStore.

STEP 9 - Translations
  Files: assets/language/en.json, ar.json, bn.json, es.json
  + more_from_same_vendor        "More from same Vendor"
  + more_store_from_this_vendor  "More Store From This Vendor"
  The module badge reuses existing keys (food, grocery, pharmacy, ecommerce).

STEP 10 - Summary blocks
  Every touched file ends with a // SUMMARY block (CLAUDE.md rule).

--------------------------------------------------------------------------------
HOW IT RUNS, END TO END
--------------------------------------------------------------------------------
  1. User opens a store -> initDataCall loads details -> getVendorStores(vendorId)
  2. Controller -> service -> repository -> API
  3. Answer becomes a VendorStoresModel; controller checks it still matches the
     open store's vendor, saves it, calls update()
  4. Store page redraws; 2+ stores -> the link appears
  5. User taps the link -> sheet opens with the data already loaded
  6. User taps another store -> sheet closes, that store replaces the page,
     its initDataCall runs, and the cycle starts again

--------------------------------------------------------------------------------
OVERALL SUMMARY
--------------------------------------------------------------------------------
  New files           2   vendor_stores_model.dart, vendor_stores_bottom_sheet.dart
  New classes         5   VendorStoresModel, VendorProfile, VendorStoresBottomSheet,
                          _VendorHeader, _VendorStoreTile
  New methods         5   getVendorStores in repo interface, repo, service
                          interface, service, controller
  Sheet functions     2   show, _openStore
  New state           1   _vendorStores + getter vendorStores (StoreController)
  New constant        1   vendorStoresUri (AppConstants)
  Store screen edits  2   load call in initDataCall, link in _MobileStoreOverview
  Translation keys    2   in 4 language files
  Files modified     11   7 Dart files + 4 language files

  In short: the store page asks the controller for the vendor's stores as soon
  as it knows the vendor. The request goes controller -> service -> repository
  -> API and comes back as a model. The link shows only when there are other
  stores; the sheet shows the vendor, marks the current store, and swaps to
  whichever store is tapped.

EOF
