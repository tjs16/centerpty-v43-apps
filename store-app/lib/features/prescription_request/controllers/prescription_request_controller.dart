import 'dart:async';

import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_medicine_model.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_request_model.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/services/prescription_request_service_interface.dart';
import 'package:get/get.dart';

class PrescriptionRequestController extends GetxController implements GetxService {
  final PrescriptionRequestServiceInterface prescriptionRequestServiceInterface;
  PrescriptionRequestController({required this.prescriptionRequestServiceInterface});

  /// Server limits on one offer.
  static const int maxUnavailableLines = 50;
  static const int maxAlternatives = 10;

  List<PrescriptionRequestModel>? _requestList;
  List<PrescriptionRequestModel>? get requestList => _requestList;

  final List<int> _offsetList = [];
  int _offset = 1;
  int get offset => _offset;

  int? _totalSize;
  int? get totalSize => _totalSize;

  PrescriptionRequestModel? _requestDetails;
  PrescriptionRequestModel? get requestDetails => _requestDetails;

  bool _requestNotFound = false;
  bool get requestNotFound => _requestNotFound;

  List<PrescriptionMedicineModel>? _medicineList;
  List<PrescriptionMedicineModel>? get medicineList => _medicineList;

  List<PrescriptionMedicineModel>? _alternativeMedicineList;
  List<PrescriptionMedicineModel>? get alternativeMedicineList => _alternativeMedicineList;

  String _medicineSearch = '';
  String get medicineSearch => _medicineSearch;
  int? _medicineForItemId;

  /// Search results per search text for [_medicineCacheRequestId], so a reopened dropdown shows them at once.
  final Map<String, ({List<PrescriptionMedicineModel> alternatives, List<PrescriptionMedicineModel> others})> _medicineCache = {};
  int? _medicineCacheRequestId;

  /// While a medicine dropdown is open the details screen adds room at the bottom, so the dropdown always fits below.
  bool _isMedicineDropdownOpen = false;
  bool get isMedicineDropdownOpen => _isMedicineDropdownOpen;

  void setMedicineDropdownOpen(bool isOpen, {bool notify = true}) {
    if(_isMedicineDropdownOpen == isOpen) {
      return;
    }
    _isMedicineDropdownOpen = isOpen;
    if(notify) {
      update();
    }
  }

  /// Same bottom room while an unavailable-medicine name field is being typed in, for its suggestions.
  bool _isNameSuggestionsOpen = false;
  bool get needsBottomRoom => _isMedicineDropdownOpen || _isNameSuggestionsOpen;

  void setNameSuggestionsOpen(bool isOpen, {bool notify = true}) {
    if(_isNameSuggestionsOpen == isOpen) {
      return;
    }
    _isNameSuggestionsOpen = isOpen;
    if(notify) {
      update();
    }
  }

  final List<PrescriptionOfferLine> _offerLines = [];
  List<PrescriptionOfferLine> get offerLines => _offerLines;

  final List<PrescriptionUnavailableLine> _unavailableLines = [];
  List<PrescriptionUnavailableLine> get unavailableLines => _unavailableLines;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  Future<void> getRequestList({int offset = 1, bool reload = false}) async {
    if(offset == 1) {
      _offsetList.clear();
      _offset = 1;
      if(reload) {
        _requestList = null;
      }
      update();
    }

    if(_offsetList.contains(offset)) {
      return;
    }
    _offsetList.add(offset);
    final ({List<PrescriptionRequestModel> requests, int? totalSize})? result = await prescriptionRequestServiceInterface.getRequestList(offset: offset);

    if(offset == 1) {
      _requestList = [];
    }
    _requestList ??= [];
    if(result != null) {
      _totalSize = result.totalSize;
      _requestList!.addAll(result.requests);
    }
    _offset = offset;
    update();
  }

  /// The request whose details screen is on top. Details screens can stack (a push for request B over A), and they
  /// all share the fields above, so the one underneath is kept in [_draftStack] and restored when the top one closes.
  int? _shownRequestId;
  final List<({int id, PrescriptionRequestModel? details, bool notFound, List<PrescriptionOfferLine> offerLines,
    List<PrescriptionUnavailableLine> unavailableLines})> _draftStack = [];

  /// A details screen for [id] opens: keeps the screen underneath (and its unfinished offer) aside.
  void openRequestScreen(int id) {
    if(_shownRequestId != null && _shownRequestId != id) {
      _draftStack.add((
        id: _shownRequestId!, details: _requestDetails, notFound: _requestNotFound,
        offerLines: List.of(_offerLines), unavailableLines: List.of(_unavailableLines),
      ));
    }
    _shownRequestId = id;
  }

  /// The details screen for [id] closes: the screen underneath gets its request and offer back, as it was left.
  void closeRequestScreen(int id) {
    if(_shownRequestId != id) {
      return;
    }
    if(_draftStack.isEmpty) {
      _shownRequestId = null;
      return;
    }
    final draft = _draftStack.removeLast();
    _shownRequestId = draft.id;
    _requestDetails = draft.details;
    _requestNotFound = draft.notFound;
    _offerLines..clear()..addAll(draft.offerLines);
    _unavailableLines..clear()..addAll(draft.unavailableLines);
    _medicineList = null;
    _alternativeMedicineList = null;
    _isMedicineDropdownOpen = false;
    _isNameSuggestionsOpen = false;
    scheduleMicrotask(update); // called from dispose, while the widget tree is locked
  }

  /// A response for a request that is not on screen any more goes to its kept-aside copy, never to the screen on top.
  bool _isShown(int id) => _shownRequestId == null || _shownRequestId == id;

  Future<void> getRequestDetails(int id, {bool reload = true}) async {
    if(reload) {
      _requestDetails = null;
      _requestNotFound = false;
      _offerLines.clear();
      _unavailableLines.clear();
      _medicineList = null;
      _alternativeMedicineList = null;
      _medicineCache.clear();
      _medicineCacheRequestId = null;
      _isMedicineDropdownOpen = false;
      _isNameSuggestionsOpen = false;
      update();
    }

    final ({PrescriptionRequestModel? request, bool isNotFound}) result = await prescriptionRequestServiceInterface.getRequestDetails(id);

    if(!_isShown(id)) {
      final int index = _draftStack.lastIndexWhere((draft) => draft.id == id);
      if(index != -1 && (result.isNotFound || result.request != null)) {
        final draft = _draftStack[index];
        _draftStack[index] = (
          id: id, details: result.isNotFound ? null : result.request, notFound: result.isNotFound,
          offerLines: draft.offerLines, unavailableLines: draft.unavailableLines,
        );
      }
      return;
    }

    if(result.isNotFound) {
      _requestDetails = null;
      _requestNotFound = true;
      update();
      return;
    }

    if(reload || result.request != null) {
      _requestDetails = result.request;
    }
    update();
  }

  /// Shows cached results for [search] at once (the loader only on a first load) and refreshes them in the background.
  /// [forItemId]: the picked unavailable medicine, so the server also returns its linked alternatives.
  Future<void> searchMedicines(int id, String search, {int? forItemId}) async {
    if(_medicineCacheRequestId != id) {
      _medicineCache.clear();
      _medicineCacheRequestId = id;
    }
    final String cacheKey = '${forItemId ?? ''}|$search';
    _medicineSearch = search;
    _medicineForItemId = forItemId;
    final cached = _medicineCache[cacheKey];
    _medicineList = cached?.others;
    _alternativeMedicineList = cached?.alternatives;
    update();

    final ({List<PrescriptionMedicineModel> alternatives, List<PrescriptionMedicineModel> others})? medicines = await prescriptionRequestServiceInterface.getMedicines(
      id, search: search, forItemId: forItemId,
    );

    if(_medicineCacheRequestId != id) {
      return;
    }
    if(medicines != null) {
      _medicineCache[cacheKey] = medicines;
    }
    /// A newer search was typed while this one was in flight; its result wins. A failed refresh keeps the cached list.
    if(_medicineSearch != search || _medicineForItemId != forItemId || (medicines == null && cached != null)) {
      return;
    }
    _medicineList = medicines?.others ?? [];
    _alternativeMedicineList = medicines?.alternatives ?? [];
    update();
  }

  /// A medicine and variant may appear once in the whole offer: available, unavailable or as an alternative.
  bool isAdded(PrescriptionMedicineModel medicine) {
    bool isSameMedicine(PrescriptionMedicineModel? other) => other != null && other.itemId == medicine.itemId
        && (other.variant?.toString() ?? '') == (medicine.variant?.toString() ?? '');
    bool isSame(PrescriptionOfferLine line) => isSameMedicine(line.medicine);
    return _offerLines.any(isSame)
        || _unavailableLines.any((line) => isSameMedicine(line.medicine) || line.alternatives.any(isSame));
  }

  /// Suggestions for an unavailable medicine's name: this store's out-of-stock medicines matching [search].
  /// An empty [search] lists every out-of-stock medicine (shown as soon as the field is focused).
  Future<List<PrescriptionMedicineModel>> searchOutOfStockMedicines(int id, String search) async {
    final medicines = await prescriptionRequestServiceInterface.getMedicines(id, search: search.trim());
    return (medicines?.others ?? []).where((medicine) => medicine.stock == 0).toList();
  }

  /// Turns a typed entry into a picked out-of-stock medicine; false when it is already in the offer.
  bool selectUnavailableMedicine(int index, PrescriptionMedicineModel medicine) {
    if(isAdded(medicine)) {
      return false;
    }
    _unavailableLines[index]
      ..medicine = medicine
      ..name = medicine.name ?? '';
    update();
    return true;
  }

  /// An out-of-stock pick goes to the unavailable section, where alternatives can be offered for it.
  bool addOfferLine(PrescriptionMedicineModel medicine) {
    if(isAdded(medicine)) {
      return false;
    }
    if(medicine.stock == 0) {
      if(_unavailableLines.length >= maxUnavailableLines) {
        return false;
      }
      _unavailableLines.add(PrescriptionUnavailableLine(name: medicine.name ?? '', medicine: medicine));
    } else {
      _offerLines.add(PrescriptionOfferLine(medicine: medicine));
    }
    update();
    return true;
  }

  void incrementQuantity(int index) {
    final PrescriptionOfferLine line = _offerLines[index];
    if(line.medicine.stock != null && line.quantity >= line.medicine.stock!) {
      return;
    }
    line.quantity++;
    update();
  }

  void decrementQuantity(int index) {
    if(_offerLines[index].quantity <= 1) {
      _offerLines.removeAt(index);
    } else {
      _offerLines[index].quantity--;
    }
    update();
  }

  void addUnavailableLine() {
    if(_unavailableLines.length >= maxUnavailableLines) {
      return;
    }
    _unavailableLines.add(PrescriptionUnavailableLine());
    update();
  }

  void removeUnavailableLine(int index) {
    _unavailableLines.removeAt(index);
    update();
  }

  /// No update(): the entry's own text field already shows the text.
  void setUnavailableName(int index, String name) {
    _unavailableLines[index].name = name;
  }

  bool addAlternative(int unavailableIndex, PrescriptionMedicineModel medicine) {
    final List<PrescriptionOfferLine> alternatives = _unavailableLines[unavailableIndex].alternatives;
    if(medicine.stock == 0 || isAdded(medicine) || alternatives.length >= maxAlternatives) {
      return false;
    }
    alternatives.add(PrescriptionOfferLine(medicine: medicine));
    update();
    return true;
  }

  void incrementAlternative(int unavailableIndex, int index) {
    final PrescriptionOfferLine line = _unavailableLines[unavailableIndex].alternatives[index];
    if(line.medicine.stock != null && line.quantity >= line.medicine.stock!) {
      return;
    }
    line.quantity++;
    update();
  }

  void decrementAlternative(int unavailableIndex, int index) {
    final List<PrescriptionOfferLine> alternatives = _unavailableLines[unavailableIndex].alternatives;
    if(alternatives[index].quantity <= 1) {
      alternatives.removeAt(index);
    } else {
      alternatives[index].quantity--;
    }
    update();
  }

  Future<bool> submitOffer(int id) async {
    if(_offerLines.isEmpty && _unavailableLines.isEmpty) {
      showCustomSnackBar('please_add_at_least_one_medicine'.tr);
      return false;
    }
    if(_unavailableLines.any((line) => line.medicine == null && line.name.trim().isEmpty)) {
      showCustomSnackBar('please_enter_unavailable_medicine_name'.tr);
      return false;
    }

    _isSubmitting = true;
    update();
    final ResponseModel responseModel = await prescriptionRequestServiceInterface.submitOffer(id, List.of(_offerLines), List.of(_unavailableLines));
    if(responseModel.isSuccess) {
      if(_isShown(id)) {
        _offerLines.clear();
        _unavailableLines.clear();
      } else {
        // The user opened another request meanwhile: the sent offer leaves the kept-aside copy, not the screen on top.
        final int index = _draftStack.lastIndexWhere((draft) => draft.id == id);
        if(index != -1) {
          final draft = _draftStack[index];
          _draftStack[index] = (id: id, details: draft.details, notFound: draft.notFound, offerLines: [], unavailableLines: []);
        }
      }
      await getRequestDetails(id, reload: false);
      final int index = _requestList?.indexWhere((request) => request.id == id) ?? -1;
      if(index != -1 && _requestDetails != null && _requestDetails!.id == id) {
        _requestList![index] = _requestDetails!;
      }
      showCustomSnackBar(responseModel.message, isError: false);
    } else {
      showCustomSnackBar(responseModel.message, isError: true);
    }
    _isSubmitting = false;
    update();
    return responseModel.isSuccess;
  }

  void clearPrescriptionRequestData() {
    _shownRequestId = null;
    _draftStack.clear();
    _requestList = null;
    _offsetList.clear();
    _offset = 1;
    _totalSize = null;
    _requestDetails = null;
    _requestNotFound = false;
    _medicineList = null;
    _alternativeMedicineList = null;
    _medicineSearch = '';
    _medicineForItemId = null;
    _medicineCache.clear();
    _medicineCacheRequestId = null;
    _isMedicineDropdownOpen = false;
    _isNameSuggestionsOpen = false;
    _offerLines.clear();
    _unavailableLines.clear();
    _isSubmitting = false;
  }
}
