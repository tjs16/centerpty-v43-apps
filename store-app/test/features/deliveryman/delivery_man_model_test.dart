import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart_store/features/deliveryman/domain/models/delivery_man_model.dart';

void main() {
  test('null identity images are dropped, so the model can be encoded for its route', () {
    final DeliveryManModel withNull = DeliveryManModel.fromJson({'identity_image_full_url': ['a.png', null]});
    expect(withNull.identityImageFullUrl, ['a.png']);
    expect(() => jsonEncode(withNull.toJson()), returnsNormally);

    expect(DeliveryManModel.fromJson({'identity_image_full_url': null}).identityImageFullUrl, isEmpty);
  });
}
