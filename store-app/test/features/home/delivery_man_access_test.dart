import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart_store/features/home/controllers/provider_my_stores_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';

void main() {
  ProfileModel profile({int? selfDelivery, String? model, int? planSelfDelivery}) => ProfileModel(
    stores: Store(selfDeliverySystem: selfDelivery, storeBusinessModel: model),
    subscription: planSelfDelivery == null ? null : Subscription(selfDelivery: planSelfDelivery),
  );

  test('follows the store menu rule for Delivery Man', () {
    expect(ProviderMyStoresController.allowsDeliveryMan(profile(selfDelivery: 1, model: 'commission')), isTrue);
    expect(ProviderMyStoresController.allowsDeliveryMan(profile(selfDelivery: 0, model: 'commission')), isFalse);
    expect(ProviderMyStoresController.allowsDeliveryMan(profile(selfDelivery: 1, model: 'subscription', planSelfDelivery: 1)), isTrue);
    expect(ProviderMyStoresController.allowsDeliveryMan(profile(selfDelivery: 1, model: 'subscription', planSelfDelivery: 0)), isFalse);
    expect(ProviderMyStoresController.allowsDeliveryMan(profile(selfDelivery: 1, model: 'subscription')), isFalse);
  });
}
