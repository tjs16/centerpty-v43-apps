class PaginationModel {
  int? currentPage;
  int? lastPage;
  int? perPage;
  int? total;
  int? from;
  int? to;

  PaginationModel({this.currentPage, this.lastPage, this.perPage, this.total, this.from, this.to});

  PaginationModel.fromJson(Map<String, dynamic> json) {
    currentPage = json['current_page'];
    lastPage = json['last_page'];
    perPage = json['per_page'];
    total = json['total'];
    from = json['from'];
    to = json['to'];
  }

  /// Paging read from a list response, whichever format produced it: nested under
  /// `pagination` now, flat `total_size` / `limit` / `offset` before.
  factory PaginationModel.fromBody(Map<String, dynamic> json) {
    final dynamic nested = json['pagination'];
    if (nested is Map) {
      return PaginationModel.fromJson(Map<String, dynamic>.from(nested));
    }
    return PaginationModel(
      total: _toInt(json['total_size']),
      perPage: _toInt(json['limit']),
      currentPage: _toInt(json['offset']),
    );
  }

  /// Both formats have been seen sending these as strings as well as numbers.
  static int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['current_page'] = currentPage;
    data['last_page'] = lastPage;
    data['per_page'] = perPage;
    data['total'] = total;
    data['from'] = from;
    data['to'] = to;
    return data;
  }
}

// SUMMARY
// Paging metadata for a list response, read from the nested pagination block the API sends now or
// the flat total_size / limit / offset keys it sent before.
