/// One tab of `GET business/report-tabs`: the module the vendor can report on, and its stores.
///
/// TODO: the shape comes from vendor-app-report-flow.md and has not been checked against the live
/// API yet (no token was available when this was written). Re-check once it can be called.
class ReportTabModel {
  /// `order`, `rental` or `service`: the value sent as `tab` on the report calls.
  final String key;
  final String label;
  final List<ReportTabStore> stores;

  ReportTabModel({required this.key, required this.label, required this.stores});

  factory ReportTabModel.fromJson(Map<String, dynamic> json) {
    return ReportTabModel(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      stores: json['stores'] is List
          ? (json['stores'] as List).whereType<Map>().map((store) => ReportTabStore.fromJson(Map<String, dynamic>.from(store))).toList()
          : [],
    );
  }
}

/// A store in a tab's picker; its id is sent as `store_id`.
class ReportTabStore {
  final int id;
  final String name;

  ReportTabStore({required this.id, required this.name});

  factory ReportTabStore.fromJson(Map<String, dynamic> json) {
    return ReportTabStore(id: int.tryParse(json['id'].toString()) ?? 0, name: json['name']?.toString() ?? '');
  }
}
