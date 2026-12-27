import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// Keeps connections open between requests, so a call does not pay for a new TCP and TLS handshake.
///
/// The top-level `http.get` and `http.post` build a client and close it for every call, which throws
/// the connection away each time. Isolates cannot share one of these, so each holds its own.
class ReusableHttpClient {
  /// How long an unused connection is kept. Long enough to cover the app's ten-second reporting, and
  /// kept under the server's own limit: measured against the test server, a connection survives 30
  /// seconds idle but not 60. Whichever side lets go first has to be this one, because a POST sent
  /// down a connection the server has just closed fails and cannot safely be retried.
  static const Duration idleTimeout = Duration(seconds: 25);

  HttpClient? _inner;
  late http.Client _client;

  ReusableHttpClient() {
    _open();
  }

  /// Read this for every request rather than keeping it, because [reset] replaces it.
  http.Client get client => _client;

  void _open() {
    if(kIsWeb) {
      _client = http.Client();
      return;
    }
    final HttpClient inner = HttpClient()..idleTimeout = idleTimeout;
    _inner = inner;
    _client = IOClient(inner);
  }

  /// Lets go of the kept connections, so the next request opens a fresh one.
  ///
  /// Closes the [HttpClient] directly because `IOClient.close` forces it, which would abort every
  /// other request still running. An accepted order must not fail because the network changed.
  void reset() {
    if(kIsWeb) return;
    final HttpClient? previous = _inner;
    _open();
    previous?.close();
  }

  /// Whether the request failed on the connection, as opposed to the server answering with an error.
  static bool isConnectionFailure(Object error) {
    return error is http.ClientException || error is SocketException
        || error is HttpException || error is TlsException;
  }

  /// Takes what a request threw and drops the kept connections when one of them may be dead. A socket
  /// left over from a network that is gone tends to hang rather than fail, hence the timeout.
  void resetAfter(Object error) {
    if(error is TimeoutException || isConnectionFailure(error)) reset();
  }
}
