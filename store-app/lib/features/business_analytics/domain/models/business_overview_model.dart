class BusinessEarningChartModel {
  String? period;
  double? total;
  List<String> labels = [];
  List<double> values = [];
  /// The commission given to the admin over the same period; one value per label, like [values].
  double? commissionTotal;
  List<double> commissionValues = [];

  BusinessEarningChartModel({this.period, this.total, this.labels = const [], this.values = const [], this.commissionTotal, this.commissionValues = const []});

  BusinessEarningChartModel.fromJson(Map<String, dynamic> json) {
    period = json['period'];
    total = double.tryParse(json['total'].toString()) ?? 0;
    labels = json['labels'] is List ? (json['labels'] as List).map((label) => label.toString()).toList() : [];
    values = _doubles(json['values']);
    commissionTotal = double.tryParse(json['commission_total'].toString()) ?? 0;
    commissionValues = _doubles(json['commission_values']);
  }

  static List<double> _doubles(dynamic list) => list is List ? list.map((value) => double.tryParse(value.toString()) ?? 0).toList() : [];
}

class BusinessTopItemModel {
  int? id;
  int? storeId;
  String? name;
  String? imageFullUrl;
  int? orderCount;
  double? avgRating;

  BusinessTopItemModel({this.id, this.storeId, this.name, this.imageFullUrl, this.orderCount, this.avgRating});

  BusinessTopItemModel.fromJson(Map<String, dynamic> json) {
    id = int.tryParse(json['id'].toString());
    storeId = json['store'] is Map ? int.tryParse(json['store']['id'].toString()) : null;
    name = json['name'];
    imageFullUrl = json['image_full_url'];
    orderCount = int.tryParse(json['order_count'].toString()) ?? 0;
    avgRating = double.tryParse(json['avg_rating'].toString()) ?? 0;
  }
}
