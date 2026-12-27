import 'package:sixam_mart_store/helper/data_parser_helper.dart';

class ProviderMyStoreModel {
  int? id;
  String? name;
  String? logoFullUrl;
  String? coverPhotoFullUrl;
  String? address;
  int? moduleId;
  String? moduleName;
  String? moduleType;
  String? approvalStatus;
  bool? active;
  /// Not in the `business/my-stores` reply yet (only `business/stores` sends them), so null until it does.
  int? itemsCount;
  int? activeOrdersCount;
  /// TODO: unconfirmed field — `business/my-stores` is not documented to send
  /// `verified_seller` (the store profile does). Check the real reply and ask
  /// backend to add it if missing; until then the badge simply stays hidden.
  bool? verifiedSeller;

  ProviderMyStoreModel({
    this.id, this.name, this.logoFullUrl, this.coverPhotoFullUrl, this.address, this.moduleId, this.moduleName,
    this.moduleType, this.approvalStatus, this.active, this.itemsCount, this.activeOrdersCount, this.verifiedSeller,
  });

  ProviderMyStoreModel.fromJson(Map<String, dynamic> json) {
    id = int.tryParse(json['id'].toString());
    name = json['name'];
    logoFullUrl = json['logo_full_url'];
    coverPhotoFullUrl = json['cover_photo_full_url'];
    address = json['address'];
    moduleId = int.tryParse(json['module_id'].toString());
    moduleName = json['module_name'];
    moduleType = json['module_type'];
    approvalStatus = json['approval_status'];
    active = json['active'] == true || json['active'] == 1;
    itemsCount = json['items_count'] != null ? int.tryParse(json['items_count'].toString()) : null;
    activeOrdersCount = json['active_orders_count'] != null ? int.tryParse(json['active_orders_count'].toString()) : null;
    // TODO: provisional key, same name as the store profile's; confirm against the my-stores reply.
    verifiedSeller = DataParserHelper.parseBool(json['verified_seller']);
  }
}
