import 'package:sixam_mart_store/api/api_response.dart';
import 'package:sixam_mart_store/helper/data_parser_helper.dart';

/// One page of `GET business/stores`.
class ManagedStoreListModel {
  List<ManagedStoreModel> stores;
  PaginationModel? pagination;

  ManagedStoreListModel({required this.stores, this.pagination});
}

/// A row of `GET business/stores` — both the Store List and the Requested List tab.
class ManagedStoreModel {
  int? id;
  String? name;
  String? logoFullUrl;
  String? coverPhotoFullUrl;
  String? address;
  String? phone;
  String? email;
  int? moduleId;
  String? moduleName;
  String? moduleType;
  int? zoneId;
  String? approvalStatus;
  String? rejectionNote;
  bool? active;
  bool? canToggleActive;
  String? storeBusinessModel;
  bool? needsPlan;
  int? itemsCount;
  int? activeOrdersCount;
  String? createdAt;
  /// TODO: dummy key — `updated_at` is assumed to be on the `business/stores` rows and the details payload,
  /// but the backend has not confirmed it (nor that it moves when the admin approves). Re-check once the API lands.
  String? updatedAt;
  bool? verifiedSeller;

  ManagedStoreModel.fromJson(Map<String, dynamic> json) {
    id = int.tryParse(json['id'].toString());
    name = json['name'];
    logoFullUrl = json['logo_full_url'];
    coverPhotoFullUrl = json['cover_photo_full_url'];
    address = json['address'];
    phone = json['phone'];
    email = json['email'];
    moduleId = int.tryParse(json['module_id'].toString());
    moduleName = json['module_name'];
    moduleType = json['module_type'];
    zoneId = int.tryParse(json['zone_id'].toString());
    approvalStatus = json['approval_status'];
    rejectionNote = json['rejection_note'];
    active = _toBool(json['active']);
    canToggleActive = _toBool(json['can_toggle_active']);
    storeBusinessModel = json['store_business_model'];
    needsPlan = _toBool(json['needs_plan']);
    itemsCount = int.tryParse(json['items_count'].toString()) ?? 0;
    activeOrdersCount = int.tryParse(json['active_orders_count'].toString()) ?? 0;
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
    verifiedSeller = DataParserHelper.parseBool(json['verified_seller']);
  }

  /// Approved and updated within the last day — the "Your store is active now" banner is only for these.
  /// No `updated_at` means we can't tell it is new, so it counts as old.
  bool get isRecentlyApproved {
    final DateTime? updated = DateTime.tryParse(updatedAt ?? '');
    return approvalStatus == 'approved' && updated != null && DateTime.now().difference(updated) < const Duration(days: 1);
  }

  /// Pending and denied always show their banner; an approved store only while it is new.
  bool get showsStatusBanner => approvalStatus != 'approved' || isRecentlyApproved;

  static bool _toBool(dynamic value) => value == true || value == 1 || value == '1';
}
