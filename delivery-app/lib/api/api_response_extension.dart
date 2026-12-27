import 'package:get/get.dart';
import 'package:sixam_mart_delivery/common/models/error_response.dart';

extension ApiResponseExtension on Response {

  bool get hasEnvelope => body is Map && (body as Map).containsKey('identical_code');
  dynamic get content => hasEnvelope ? body['content'] : body;
  String? get apiMessage => body is Map ? body['message'] : null;

  /// `errors[0].code` — the machine-readable half of a failure, which [apiMessage] does not carry.
  ///
  /// Only reachable on a call made with `handleError: false`: the default path hands the response to
  /// [ApiChecker] and returns an empty one, so by the time a caller sees it there is no body left to
  /// read a code out of.
  String? get errorCode {
    if(body is! Map) return null;

    try {
      final List<Errors>? errors = ErrorResponse.fromJson(body).errors;
      return (errors == null || errors.isEmpty) ? null : errors.first.code;
    } catch(_) {
      return null;
    }
  }

  List<dynamic> get contentList {
    dynamic data = content;
    if(data is List) {return data;}
    if(data is Map && data['data'] is List) {return data['data'];}
    return [];
  }

  Map<String, dynamic>? get contentObject {
    dynamic data = content;
    if(data is! Map) {return null;}
    if(data['data'] is Map) {return Map<String, dynamic>.from(data['data']);}
    return Map<String, dynamic>.from(data);
  }
}

// SUMMARY
// Reads a response whichever format produced it: whether it carries the envelope, the payload
// inside it, the API message, and the list, single object or paging metadata within that payload.
