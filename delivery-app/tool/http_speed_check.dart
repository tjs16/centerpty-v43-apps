// Compares the old way of calling (a new client per request) with the new one (a shared client), on
// whatever network the device is on. The calls alternate, so a server slowing down hits both equally.
//
//   flutter run --profile -t tool/http_speed_check.dart
//
// Results print to the console; the phone's screen stays blank. It installs over the app, so run the
// app again afterwards. Dart only, so `dart tool/http_speed_check.dart` works on a computer too.
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

const String url = 'https://6ammart-test.6amdev.xyz/api/v1/config';
const int rounds = 30;

String summary(List<int> milliseconds) {
  final List<int> sorted = [...milliseconds]..sort();
  int at(double percentile) => sorted[((sorted.length - 1) * percentile).round()];
  return 'p50 ${at(.5)}ms   p90 ${at(.9)}ms   (${sorted.length} calls)';
}

Future<void> main() async {
  final Uri uri = Uri.parse(url);
  final http.Client shared = IOClient(HttpClient()..idleTimeout = const Duration(seconds: 25));
  final List<int> oldWay = [], newWay = [];

  Future<void> measure(List<int> into, Future<http.Response> Function() call) async {
    final Stopwatch stopwatch = Stopwatch()..start();
    try {
      final http.Response response = await call().timeout(const Duration(seconds: 30));
      if(response.statusCode == 200) into.add(stopwatch.elapsedMilliseconds);
    } catch(e) {
      print('failed: ${e.runtimeType}');
    }
  }

  print('Running $rounds rounds against $url ...');
  await shared.get(uri); // The first shared call has to connect, as it would on opening the app.
  for(int round = 0; round < rounds; round++) {
    await measure(oldWay, () => http.get(uri));
    await measure(newWay, () => shared.get(uri));
  }

  print('New client per call (before): ${oldWay.isEmpty ? 'no successful calls' : summary(oldWay)}');
  print('Shared client (after):        ${newWay.isEmpty ? 'no successful calls' : summary(newWay)}');
  shared.close();
  print('Done.');
  exit(0);
}
