import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/io_client.dart';
import 'package:http_parser/http_parser.dart';
import 'package:sixam_mart_store/api/api_checker.dart';
import 'package:sixam_mart_store/common/models/api_error.dart';
import 'package:sixam_mart_store/util/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' as foundation;

class ApiClient extends GetxService {
  final String appBaseUrl;
  final SharedPreferences sharedPreferences;
  static const String noInternetMessage = 'Connection to API server failed due to internet connection';
  final int timeoutInSeconds = 30;

  /// How long an idle connection stays open for the next request (keep-alive TTL).
  /// Reusing it skips DNS, TCP and TLS, which costs several round trips on mobile networks.
  static const Duration _keepAliveTimeout = Duration(seconds: 30);

  /// Gives up on opening a connection sooner than the whole-request timeout, so a dead
  /// network fails fast instead of hanging for [timeoutInSeconds].
  static const Duration _connectTimeout = Duration(seconds: 15);

  /// Bodies at least this long are decoded on a background isolate so the UI doesn't stutter.
  static const int _isolateDecodeThreshold = 50 * 1024;

  /// One client for the app's lifetime. The top-level `http.get` etc. open and close a client
  /// per call, so every request used to pay a fresh handshake.
  late final http.Client _client = _createClient();

  String? token;
  String? type;
  late Map<String, String> _mainHeaders;

  /// The last values handed to [updateHeader], so the store can be switched without the callers.
  String? _headerToken;
  String? _headerLanguageCode;
  int? _headerModuleId;
  String? _headerType;

  ApiClient({required this.appBaseUrl, required this.sharedPreferences}) {
    token = sharedPreferences.getString(AppConstants.token);
    type = sharedPreferences.getString(AppConstants.type);
    if(foundation.kDebugMode) {
      debugPrint('Token: $token');
      debugPrint('Type: $type');
    }
    updateHeader(token, sharedPreferences.getString(AppConstants.languageCode), null, type);
  }

  static http.Client _createClient() {
    if(foundation.kIsWeb) return http.Client();
    final HttpClient httpClient = HttpClient()
      ..idleTimeout = _keepAliveTimeout
      ..connectionTimeout = _connectTimeout;
    return IOClient(httpClient);
  }

  @override
  void onClose() {
    _client.close();
    super.onClose();
  }

  void updateHeader(String? token, String? languageCode, int? moduleID, String? type) {
    _headerToken = token;
    _headerLanguageCode = languageCode;
    _headerModuleId = moduleID;
    _headerType = type;
    final int? selectedStoreId = storeId;
    _mainHeaders = {
      'Content-Type': 'application/json; charset=UTF-8',
      AppConstants.localizationKey: languageCode ?? AppConstants.languages[0].languageCode!,
      if(selectedStoreId != null && moduleID != null) AppConstants.moduleId: moduleID.toString(),
      'Authorization': 'Bearer $token',
      'vendorType': type??'',
      if(selectedStoreId != null) 'storeId': selectedStoreId.toString(),
    };
  }

  /// The store the app is working inside, or null at business level. Held in memory only,
  /// so every launch starts at the provider home.
  int? _storeId;
  int? get storeId => _storeId;

  Future<void> setStoreId(int? storeId, {int? moduleId}) async {
    _storeId = storeId;
    updateHeader(_headerToken, _headerLanguageCode, storeId != null ? moduleId : null, _headerType);
  }

  Map<String, String> getHeader() => _mainHeaders;

  Future<Response> getData(String uri, {Map<String, dynamic>? query, Map<String, String>? headers, bool handleError = true}) async {
    try {
      _logRequest(uri);
      final Uri url = Uri.parse(appBaseUrl+uri);
      http.Response response;
      try {
        response = await _client.get(url, headers: headers ?? _mainHeaders).timeout(Duration(seconds: timeoutInSeconds));
      } on http.ClientException {
        // A kept-alive connection the server had just closed fails at once; GET is safe to repeat.
        response = await _client.get(url, headers: headers ?? _mainHeaders).timeout(Duration(seconds: timeoutInSeconds));
      }
      return await _handle(response, uri, handleError);
    } catch (e) {
      return const Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  Future<Response> postData(String uri, dynamic body, {Map<String, String>? headers, bool handleError = true}) async {
    try {
      _logRequest(uri, body: body);
      http.Response response = await _client.post(
        Uri.parse(appBaseUrl+uri),
        body: jsonEncode(body),
        headers: headers ?? _mainHeaders,
      ).timeout(Duration(seconds: timeoutInSeconds));
      return await _handle(response, uri, handleError);
    } catch (e) {
      return const Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  Future<Response> postMultipartData(String uri, Map<String, String> body, List<MultipartBody> multipartBody, {List<MultipartDocument>? multipartDocument, Map<String, String>? headers, bool handleError = true, List<MapEntry<String, String>>? repeatedFields}) async {
    try {
      _logRequest(uri, body: '$body with ${multipartBody.length} and multipart ${multipartDocument?.length}');
      http.MultipartRequest request = http.MultipartRequest('POST', Uri.parse(appBaseUrl+uri));
      request.headers.addAll(headers ?? _mainHeaders);
      for(MultipartBody multipart in multipartBody) {
        if(multipart.file != null) {
          if(foundation.kIsWeb) {
            Uint8List list = await multipart.file!.readAsBytes();
            request.files.add(http.MultipartFile.fromBytes(
              multipart.key, list, filename: basename(multipart.file!.path), contentType: MediaType('image', 'jpg'),
            ));
          }else {
            // Streams the file from disk instead of reading it into memory first.
            request.files.add(await http.MultipartFile.fromPath(
              multipart.key, multipart.file!.path, filename: multipart.file!.path.split('/').last,
            ));
          }
        }
      }

      if(multipartDocument != null && multipartDocument.isNotEmpty){
        for(MultipartDocument file in multipartDocument){
          request.files.add(await http.MultipartFile.fromPath(file.key, file.file!.path, filename: basename(file.file!.path)));
        }
      }

      request.fields.addAll(body);
      // `fields` is a map, so a key that repeats (`pickup_zones[]`) goes out as value parts without a filename, which the server reads as plain fields.
      for(MapEntry<String, String> field in repeatedFields ?? const <MapEntry<String, String>>[]) {
        request.files.add(http.MultipartFile.fromString(field.key, field.value));
      }
      http.Response response = await http.Response.fromStream(await _client.send(request));
      return await _handle(response, uri, handleError);
    } catch (e) {
      return const Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  Future<Response> putData(String uri, dynamic body, {Map<String, String>? headers, bool handleError = true}) async {
    try {
      _logRequest(uri, body: body);
      http.Response response = await _client.put(
        Uri.parse(appBaseUrl+uri),
        body: jsonEncode(body),
        headers: headers ?? _mainHeaders,
      ).timeout(Duration(seconds: timeoutInSeconds));
      return await _handle(response, uri, handleError);
    } catch (e) {
      return const Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  Future<Response> deleteData(String uri, {Map<String, String>? headers, bool handleError = true}) async {
    try {
      _logRequest(uri);
      http.Response response = await _client.delete(
        Uri.parse(appBaseUrl+uri),
        headers: headers ?? _mainHeaders,
      ).timeout(Duration(seconds: timeoutInSeconds));
      return await _handle(response, uri, handleError);
    } catch (e) {
      return const Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  /// Logs only in debug builds: release logs would otherwise carry the bearer token.
  void _logRequest(String uri, {Object? body}) {
    if(!foundation.kDebugMode) return;
    debugPrint('====> API Call: $uri\nHeader: $_mainHeaders');
    if(body != null) debugPrint('====> API Body: $body');
  }

  Future<Response> _handle(http.Response response, String uri, bool handleError) async {
    final String text = response.body;
    final dynamic body = text.length < _isolateDecodeThreshold ? _tryDecode(text) : await foundation.compute(_tryDecode, text);
    return _buildResponse(response, body, uri, handleError);
  }

  Response handleResponse(http.Response response, String uri, bool handleError) {
    return _buildResponse(response, _tryDecode(response.body), uri, handleError);
  }

  static dynamic _tryDecode(String text) {
    try {
      return jsonDecode(text);
    } catch (_) {
      return null;
    }
  }

  Response _buildResponse(http.Response response, dynamic body, String uri, bool handleError) {
    Response response0 = Response(
      body: body ?? response.body, bodyString: response.body.toString(),
      headers: response.headers, statusCode: response.statusCode, statusText: response.reasonPhrase,
    );
    if(response0.isSuccessful) {
      if(response0.statusCode != 200) {
        response0 = Response(
          body: response0.body, bodyString: response0.bodyString, headers: response0.headers,
          statusCode: 200, statusText: response0.statusText,
        );
      }
    } else {
      ApiError error = ApiError.fromResponse(response0);
      response0 = Response(
        body: response0.body, bodyString: response0.bodyString, headers: response0.headers,
        statusCode: error.statusCode, statusText: error.message,
      );
    }
    if(foundation.kDebugMode) {
      log('====> API Response: [${response.statusCode}] $uri\n${response0.body}');
    }
    if(handleError) {
      if(response0.statusCode == 200) {
        return response0;
      } else {
        ApiChecker.checkApi(response0);
        return const Response();
      }
    } else {
      return response0;
    }
  }
}

class MultipartBody {
  String key;
  XFile? file;

  MultipartBody(this.key, this.file);
}

class MultipartDocument {
  String key;
  XFile? file;
  MultipartDocument(this.key, this.file);
}
