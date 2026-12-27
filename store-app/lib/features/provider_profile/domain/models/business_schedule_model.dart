/// One opening-hours slot from `GET business/config` → `schedules[]`.
/// The tracker shows the list empty, so the row keys follow the store schedule's.
class BusinessScheduleModel {
  int? id;
  int? day;
  String? openingTime;
  String? closingTime;

  BusinessScheduleModel({this.id, this.day, this.openingTime, this.closingTime});

  BusinessScheduleModel.fromJson(Map<String, dynamic> json) {
    id = int.tryParse(json['id'].toString());
    day = int.tryParse(json['day'].toString());
    openingTime = _hourMinute(json['opening_time']);
    closingTime = _hourMinute(json['closing_time']);
  }

  /// The server sends `H:i:s`; the app works in `HH:mm`.
  static String? _hourMinute(dynamic time) {
    final String? value = time?.toString();
    return value != null && value.length >= 5 ? value.substring(0, 5) : value;
  }
}
