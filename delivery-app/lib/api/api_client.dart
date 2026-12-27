import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:sixam_mart_delivery/api/api_checker.dart';
import 'package:sixam_mart_delivery/api/reusable_http_client.dart';
import 'package:sixam_mart_delivery/common/models/error_response.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' as foundation;
import 'package:path/path.dart';
import 'package:http_parser/http_parser.dart';

class ApiClient extends GetxService {
  final String appBaseUrl;
  final SharedPreferences sharedPreferences;
  static const String noInternetMessage = 'Connection to API server failed due to internet connection';
  static const String timeoutMessage = 'The server took too long to respond. Please try again.';
  final int timeoutInSeconds;

  /// Longer than [timeoutInSeconds] because the clock covers sending the whole file, and a delivery
  /// proof photo on a weak connection can take far longer than an ordinary call.
  final int uploadTimeoutInSeconds;

  final ReusableHttpClient _http = ReusableHttpClient();
  StreamSubscription<List<ConnectivityResult>>? _networkChanges;
  List<ConnectivityResult>? _lastNetworks;

  String? token;
  late Map<String, String> _mainHeaders;

  ApiClient({
    required this.appBaseUrl, required this.sharedPreferences,
    this.timeoutInSeconds = 30, this.uploadTimeoutInSeconds = 180,
  }) {
    token = sharedPreferences.getString(AppConstants.token);

    updateHeader(token, sharedPreferences.getString(AppConstants.languageCode));
  }

  @override
  void onInit() {
    super.onInit();
    _networkChanges = Connectivity().onConnectivityChanged.listen(onNetworksChanged);
  }

  @override
  void onClose() {
    _networkChanges?.cancel();
    _http.reset();
    super.onClose();
  }

  /// A connection opened on Wi-Fi is dead once the phone moves to mobile data, and would otherwise
  /// hang the next call until it times out. The first event only says what the network already is.
  @foundation.visibleForTesting
  void onNetworksChanged(List<ConnectivityResult> networks) {
    final List<ConnectivityResult>? previous = _lastNetworks;
    _lastNetworks = networks;
    if(previous != null && !foundation.setEquals(previous.toSet(), networks.toSet())) {
      _http.reset();
    }
  }

  void updateHeader(String? token, String? languageCode, {String? zoneId}) {
    _mainHeaders = {
      'Content-Type': 'application/json; charset=UTF-8',
      AppConstants.localizationKey: languageCode ?? AppConstants.languages[0].languageCode!,
      'zoneId': zoneId ?? sharedPreferences.getString(AppConstants.cacheZoneId) ?? '0',
      'Authorization': 'Bearer $token'
    };
  }

  /// Runs a request and turns whatever goes wrong into the status 1 response callers already expect.
  Future<Response> _request(String uri, bool handleError, Future<http.Response> Function() send, {bool retryOnConnectionFailure = false, int? timeoutSeconds}) async {
    try {
      final Duration timeout = Duration(seconds: timeoutSeconds ?? timeoutInSeconds);
      http.Response response;
      try {
        response = await send().timeout(timeout);
      } catch (e) {
        _http.resetAfter(e);
        if(!retryOnConnectionFailure || !ReusableHttpClient.isConnectionFailure(e)) rethrow;
        response = await send().timeout(timeout);
      }
      return handleResponse(response, uri, handleError);
    } on TimeoutException {
      return const Response(statusCode: 1, statusText: timeoutMessage);
    } catch (e) {
      if(foundation.kDebugMode) debugPrint('====> API Failed: $uri\n$e');
      return const Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  /// In debug builds only, and never with the bearer token: `debugPrint` still runs in release, where
  /// anything it prints reaches the device log.
  void _logRequest(String uri, [Object? body]) {
    if(foundation.kDebugMode) {
      debugPrint('====> API Call: $uri\nHeader: ${{..._mainHeaders}..remove('Authorization')}');
      if(body != null) debugPrint('====> API Body: $body');
    }
  }

  /// The only verb retried after a connection failure. A POST may have reached the server before the
  /// connection died, and sending it again could accept an order or take a payment twice.
  Future<Response> getData(String uri, {Map<String, dynamic>? query, Map<String, String>? headers, bool handleError = true}) {
    _logRequest(uri);
    return _request(uri, handleError, retryOnConnectionFailure: true, () => _http.client.get(
      Uri.parse(appBaseUrl+uri),
      headers: headers ?? _mainHeaders,
    ));
  }

  Future<Response> postData(String uri, dynamic body, {Map<String, String>? headers, bool handleError = true}) {
    _logRequest(uri, body);
    return _request(uri, handleError, () => _http.client.post(
      Uri.parse(appBaseUrl+uri),
      body: jsonEncode(body),
      headers: headers ?? _mainHeaders,
    ));
  }

  Future<Response> postMultipartData(String uri, Map<String, String> body, List<MultipartBody> multipartBody, {Map<String, String>? headers, bool handleError = true}) async {
    try {
      _logRequest(uri, foundation.kDebugMode ? '$body with ${multipartBody.length} files' : null);
      http.MultipartRequest request = http.MultipartRequest('POST', Uri.parse(appBaseUrl+uri));
      request.headers.addAll(headers ?? _mainHeaders);
      for(MultipartBody multipart in multipartBody) {
        if(multipart.file != null) {
          if(foundation.kIsWeb) {
            Uint8List list = await multipart.file!.readAsBytes();
            http.MultipartFile part = http.MultipartFile(
              multipart.key, multipart.file!.readAsBytes().asStream(), list.length,
              filename: basename(multipart.file!.path), contentType: MediaType('image', 'jpg'),
            );
            request.files.add(part);
          }else {
            File file = File(multipart.file!.path);
            request.files.add(http.MultipartFile(
              multipart.key, file.openRead(), file.lengthSync(), filename: file.path.split('/').last,
            ));
          }
        }
      }
      request.fields.addAll(body);
      return await _request(uri, handleError, timeoutSeconds: uploadTimeoutInSeconds,
        () async => http.Response.fromStream(await _http.client.send(request)),
      );
    } catch (e) {
      return const Response(statusCode: 1, statusText: noInternetMessage);
    }
  }


  Future<Response> putData(String uri, dynamic body, {Map<String, String>? headers, bool handleError = true}) {
    _logRequest(uri, body);
    return _request(uri, handleError, () => _http.client.put(
      Uri.parse(appBaseUrl+uri),
      body: jsonEncode(body),
      headers: headers ?? _mainHeaders,
    ));
  }

  Future<Response> deleteData(String uri, {Map<String, String>? headers, bool handleError = true}) {
    _logRequest(uri);
    return _request(uri, handleError, () => _http.client.delete(
      Uri.parse(appBaseUrl+uri),
      headers: headers ?? _mainHeaders,
    ));
  }

  Response handleResponse(http.Response response, String uri, bool handleError) {
    dynamic body;
    try {
      body = jsonDecode(response.body);
    }catch(_) {}
    Response response0 = Response(
      body: body ?? response.body, bodyString: response.body.toString(),
      // Every caller branches on `== 200` and none of them tell the 2xx codes apart, so a 201
      // took the error path and showed a red snackbar. Levelled once, here.
      headers: response.headers, statusText: response.reasonPhrase,
      statusCode: isSuccess(response.statusCode) ? 200 : response.statusCode,
    );
    if(!isSuccess(response0.statusCode) && response0.body != null && response0.body is !String) {
      String? message = getErrorMessage(response0.body);
      if(message != null) {
        response0 = Response(statusCode: response0.statusCode, body: response0.body, statusText: message);
      }
    }else if(!isSuccess(response0.statusCode) && response0.body == null) {
      response0 = const Response(statusCode: 0, statusText: noInternetMessage);
    }
    if(foundation.kDebugMode) debugPrint('====> API Response: [${response.statusCode}] $uri\n${response0.body}');
    if(handleError) {
      if(isSuccess(response0.statusCode)) {
        return response0;
      } else {
        ApiChecker.checkApi(response0);
        return const Response();
      }
    } else {
      return response0;
    }
  }

  static bool isSuccess(int? statusCode) => statusCode != null && statusCode >= 200 && statusCode < 300;

  static String? getErrorMessage(dynamic body) {
    // A response that has already been handled comes back empty, and asking an empty body for its
    // errors throws — which is noise, not a parse failure worth logging.
    if(body == null) return null;

    try {
      ErrorResponse errorResponse = ErrorResponse.fromJson(body);
      if(errorResponse.errors != null && errorResponse.errors!.isNotEmpty) {
        return errorResponse.errors!.first.message;
      }
    } catch(e) {
      debugPrint('Error response parse failed: $e');
    }
    if(body is Map && body['message'] != null) {
      return body['message'].toString();
    }
    return null;
  }
}

class MultipartBody {
  String key;
  XFile? file;

  MultipartBody(this.key, this.file);
}