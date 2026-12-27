import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_delivery/api/api_client.dart';

/// A real server on loopback, because connection reuse is the behaviour under test and a fake client
/// has no connections. Do not initialise the Flutter test binding here: it replaces `HttpClient`.
void main() {
  late HttpServer server;
  late ApiClient client;
  late int requests;
  late Set<int> connections;
  late FutureOr<void> Function(HttpRequest request) respond;

  Future<void> answerOk(HttpRequest request) async {
    await request.drain<void>();
    request.response.write('{"ok":true}');
    await request.response.close();
  }

  Future<void> dropConnection(HttpRequest request) async {
    await request.drain<void>();
    (await request.response.detachSocket(writeHeaders: false)).destroy();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    requests = 0;
    connections = {};
    respond = answerOk;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((HttpRequest request) {
      requests++;
      connections.add(request.connectionInfo!.remotePort);
      respond(request);
    });
    client = ApiClient(
      appBaseUrl: 'http://${server.address.address}:${server.port}',
      sharedPreferences: await SharedPreferences.getInstance(),
      timeoutInSeconds: 1, uploadTimeoutInSeconds: 1,
    );
  });

  tearDown(() async {
    client.onClose();
    await server.close(force: true);
  });

  test('sequential calls of every verb share one connection', () async {
    await client.getData('/a');
    await client.postData('/b', {'x': 1});
    await client.putData('/c', {'x': 1});
    await client.deleteData('/d');

    expect(requests, 4);
    expect(connections, hasLength(1));
  });

  test('a GET is retried once after a dropped connection, on a new one', () async {
    respond = (request) {
      respond = answerOk;
      return dropConnection(request);
    };

    final response = await client.getData('/a');

    expect(response.statusCode, 200);
    expect(requests, 2);
    expect(connections, hasLength(2));
  });

  test('a GET that keeps failing gives up after one retry', () async {
    respond = dropConnection;

    final response = await client.getData('/a');

    expect(response.statusCode, 1);
    expect(response.statusText, ApiClient.noInternetMessage);
    expect(requests, 2);
  });

  test('POST, PUT and DELETE are never sent twice, and the next call still works', () async {
    respond = dropConnection;

    expect((await client.postData('/a', {'x': 1})).statusText, ApiClient.noInternetMessage);
    expect(requests, 1);
    expect((await client.putData('/a', {'x': 1})).statusCode, 1);
    expect(requests, 2);
    expect((await client.deleteData('/a')).statusCode, 1);
    expect(requests, 3);

    respond = answerOk;
    expect((await client.postData('/a', {'x': 1})).statusCode, 200);
  });

  test('a timeout says so, keeps status 1 for callers, and is not retried', () async {
    respond = (request) {}; // Never answers.

    final response = await client.getData('/a');

    expect(response.statusCode, 1);
    expect(response.statusText, ApiClient.timeoutMessage);
    expect(requests, 1);
  });

  test('a call after a timeout does not reuse the connection that hung', () async {
    respond = (request) {};
    await client.getData('/a');

    respond = answerOk;
    final response = await client.getData('/b');

    expect(response.statusCode, 200);
    expect(connections, hasLength(2));
  });

  test('a network change opens a new connection without aborting the call in flight', () async {
    final Completer<void> release = Completer<void>();
    await client.getData('/warm');
    client.onNetworksChanged([ConnectivityResult.wifi]);

    respond = (request) async {
      await release.future;
      await answerOk(request);
    };
    final inFlight = client.postData('/accept-order', {'id': 1});
    await Future<void>.delayed(const Duration(milliseconds: 100));

    client.onNetworksChanged([ConnectivityResult.mobile]);
    release.complete();

    expect((await inFlight).statusCode, 200);

    respond = answerOk;
    await client.getData('/next');
    expect(connections, hasLength(2));
  });

  test('a repeated network event keeps the connection', () async {
    client.onNetworksChanged([ConnectivityResult.wifi]);
    await client.getData('/a');
    client.onNetworksChanged([ConnectivityResult.wifi]);
    await client.getData('/b');

    expect(connections, hasLength(1));
  });

  group('uploads', () {
    late Directory directory;
    late File file;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('api_client_test');
      file = File('${directory.path}/proof.jpg')..writeAsStringSync('photo-bytes');
    });

    tearDown(() => directory.delete(recursive: true));

    test('sends the file contents', () async {
      String? received;
      respond = (request) async {
        received = String.fromCharCodes(await request.expand((chunk) => chunk).toList());
        request.response.write('{"ok":true}');
        await request.response.close();
      };

      final response = await client.postMultipartData('/upload', {'order_id': '7'}, [MultipartBody('proof', XFile(file.path))]);

      expect(response.statusCode, 200);
      expect(received, contains('photo-bytes'));
      expect(received, contains('order_id'));
    });

    test('times out instead of hanging, and is not retried', () async {
      respond = (request) {};

      final response = await client.postMultipartData('/upload', {}, [MultipartBody('proof', XFile(file.path))]);

      expect(response.statusText, ApiClient.timeoutMessage);
      expect(requests, 1);
    });
  });
}
