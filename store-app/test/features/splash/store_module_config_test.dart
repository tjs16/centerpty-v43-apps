import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/auth/domain/services/auth_service_interface.dart';
import 'package:sixam_mart_store/features/order/controllers/order_controller.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_model.dart';
import 'package:sixam_mart_store/features/order/domain/services/order_service_interface.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/profile/domain/services/profile_service_interface.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/splash/domain/services/splash_service_interface.dart';

class _FakeProfileService implements ProfileServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeOrderService implements OrderServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSplashService implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthService implements AuthServiceInterface {
  @override
  bool isNotificationActive() => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends AuthController {
  final int? openStoreId;
  final String savedType;
  _Auth(this.openStoreId, this.savedType) : super(authServiceInterface: _FakeAuthService());
  @override
  int? get selectedStoreId => openStoreId;
  @override
  String getModuleType() => savedType;
}

class _Profile extends ProfileController {
  final ProfileModel? profile;
  _Profile(this.profile) : super(profileServiceInterface: _FakeProfileService());
  @override
  ProfileModel? get profileModel => profile;
}

class _Order extends OrderController {
  final OrderModel? order;
  _Order(this.order) : super(orderServiceInterface: _FakeOrderService());
  @override
  OrderModel? get orderModel => order;
}

void main() {
  tearDown(Get.reset);

  String? moduleType({String? store, String? order, int? openStoreId, String savedType = ''}) {
    Get.put<AuthController>(_Auth(openStoreId, savedType));
    Get.put<ProfileController>(_Profile(store == null ? null : ProfileModel(stores: Store(module: Module(moduleType: store)))));
    Get.put<OrderController>(_Order(order == null ? null : OrderModel(moduleType: order)));
    return SplashController(splashServiceInterface: _FakeSplashService()).storeModuleType;
  }

  test('with no store open, the opened order supplies the module', () {
    expect(moduleType(order: 'food'), 'food');
  });

  test('an open store wins over the order', () {
    expect(moduleType(store: 'grocery', order: 'food'), 'grocery');
  });

  test('inside a store, the saved module is used while the profile is still loading', () {
    expect(moduleType(openStoreId: 208, savedType: 'food'), 'food');
    Get.reset();
    expect(moduleType(openStoreId: 208, savedType: 'grocery', order: 'food'), 'grocery');
  });

  test('a saved module left over from an earlier session is ignored with no store open', () {
    expect(moduleType(savedType: 'rental', order: 'food'), 'food');
  });

  test('nothing to read gives null rather than a null-check crash', () {
    expect(moduleType(), isNull);
  });
}
