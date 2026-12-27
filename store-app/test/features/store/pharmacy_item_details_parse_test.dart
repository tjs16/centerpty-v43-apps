import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/models/config_model.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';

/// `Item.fromJson` asks the store's module whether it uses food variations; pharmacy does not.
class _FakeSplash extends GetxController implements SplashController {
  @override
  Module getStoreModuleConfig() => Module(newVariation: false);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Item.fromJson pharmacy details', () {
    setUp(() => Get.put<SplashController>(_FakeSplash()));
    tearDown(Get.reset);

    test('reads the specification fields and the alternatives', () {
      final Item item = Item.fromJson({
        'id': 640,
        'name': 'Napa 500mg',
        'strength': '500 mg',
        'manufacturer': 'Beximco Pharmaceuticals Ltd',
        'medicine_form_id': '28',
        'unit_value': 10,
        'generic_name': 'Paracetamol',
        'is_basic': '1',
        'is_prescription_required': 0,
        'common_condition_id': 3,
        'alternatives': [
          {'id': 641, 'name': 'Ace 500mg', 'stock': 10, 'short_description': '10 tablets'},
        ],
      });

      expect(item.strength, '500 mg');
      expect(item.manufacturer, 'Beximco Pharmaceuticals Ltd');
      expect(item.medicineFormId, 28);
      expect(item.unitValue, '10');
      expect(item.genericName, ['Paracetamol']);
      expect(item.isBasicMedicine, 1);
      expect(item.isPrescriptionRequired, 0);
      expect(item.conditionId, 3);
      expect(item.alternatives, hasLength(1));
      expect(item.alternatives!.first.name, 'Ace 500mg');
      expect(item.alternatives!.first.stock, 10);
    });

    test('reads alternatives sent as raw rows with JSON-string lists', () {
      final Item item = Item.fromJson({
        'id': 621,
        'alternatives': [
          {'id': '642', 'name': 'Ace', 'stock': '4', 'image_full_url': 'https://example.com/ace.png', 'category_ids': '[{"id":21,"position":1}]', 'variations': '[]'},
        ],
      });

      expect(item.alternatives!.single.id, 642);
      expect(item.alternatives!.single.stock, 4);
      expect(item.alternatives!.single.imageFullUrl, 'https://example.com/ace.png');
    });

    test('keeps a list of generic names and reads condition_id', () {
      final Item item = Item.fromJson({'id': 1, 'generic_name': ['Paracetamol', 'Caffeine'], 'condition_id': '7'});

      expect(item.genericName, ['Paracetamol', 'Caffeine']);
      expect(item.conditionId, 7);
    });

    test('leaves missing pharmacy fields null', () {
      final Item item = Item.fromJson({'id': 1, 'name': 'Rice'});

      expect(item.strength, isNull);
      expect(item.medicineFormId, isNull);
      expect(item.genericName, isNull);
      expect(item.isBasicMedicine, isNull);
      expect(item.conditionId, isNull);
      expect(item.alternatives, isNull);
    });
  });
}
