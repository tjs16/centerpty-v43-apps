import 'package:get/get_connect/http/src/response/response.dart';

abstract class RideOrderServiceInterface {
  arrivalPickupPoint(String legId) {}

  Response<dynamic> sendIdleTime(String legId, double idleMin) {
    return Response(statusCode: 200, statusText: 'OK', body: null);
  }
}
  