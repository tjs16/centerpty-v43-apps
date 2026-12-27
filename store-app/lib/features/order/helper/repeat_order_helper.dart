import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:sixam_mart_store/features/order/domain/models/repeat_log_model.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';

class RepeatOrderHelper {
  static const List<String> groupKeys = ['ongoing', 'completed', 'upcoming', 'canceled'];

  static Map<String, List<RepeatLogOrderModel>> groupOrders(List<RepeatLogOrderModel>? orders) {
    final Map<String, List<RepeatLogOrderModel>> groups = {};
    for (final String key in groupKeys) {
      final List<RepeatLogOrderModel> list = (orders ?? []).where((order) => order.group == key).toList();
      if (list.isNotEmpty) {
        groups[key] = list;
      }
    }
    return groups;
  }

  /// `DateTime.tryParse` of a schedule value. A value with a zone (ISO `Z`) is shown in local time,
  /// a naive one stays as-is like the rest of the app. Null for null or junk.
  static DateTime? parseDate(String? date) {
    final DateTime? parsed = date == null ? null : DateTime.tryParse(date);
    return (parsed?.isUtc ?? false) ? parsed!.toLocal() : parsed;
  }

  static List<String> sortedScheduleDates(List<RepeatLogOrderModel>? orders) {
    final List<String> dates = (orders ?? []).map((order) => order.scheduleAt)
        .whereType<String>().where((date) => parseDate(date) != null).toList();
    dates.sort((a, b) => parseDate(a)!.compareTo(parseDate(b)!));
    return dates;
  }

  static String weekDays(List<String> dates) => _distinct(dates, DateFormat('EEEE'));

  static String months(List<String> dates) => _distinct(dates, DateFormat('MMM'));

  static List<String> customDateLabels(List<String> dates) => dates.map((date) =>
      '${DateFormat('dd MMM yyyy').format(parseDate(date)!)}, (${DateFormat('hh:mm a').format(parseDate(date)!)})').toList();

  static String time(List<String> dates) => dates.isEmpty ? '' : DateFormat('hh:mm a').format(parseDate(dates.first)!);

  static String padCount(int? count) => (count ?? 0).toString().padLeft(2, '0');

  static String dayDate(String date) => DateFormat('EEEE, dd-MMM-yyyy').format(parseDate(date)!);

  /// Same output as `DateConverterHelper.dateTimeToDayMonthAndTime`, for any `parseDate` value.
  static String dayMonthAndTime(String date) => DateFormat(
    'dd MMM yyyy, ${Get.find<SplashController>().configModel!.timeformat == '24' ? 'HH:mm' : 'hh:mm a'}',
  ).format(parseDate(date)!);

  static String _distinct(List<String> dates, DateFormat format) {
    final List<String> names = [];
    for (final String date in dates) {
      final String name = format.format(parseDate(date)!);
      if (!names.contains(name)) {
        names.add(name);
      }
    }
    return names.join(', ');
  }
}
