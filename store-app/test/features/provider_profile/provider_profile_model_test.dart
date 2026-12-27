import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart_store/features/auth/domain/models/module_permission_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/provider_profile_model.dart';

void main() {
  test('business profile reads employee_role {id, name}', () {
    final model = ProviderProfileModel.fromJson({
      'id': 1, 'is_employee': true,
      'employee_role': {'id': 4, 'name': 'Role 1'},
    });
    expect(model.isEmployee, isTrue);
    expect(model.employeeRoleId, 4);
    expect(model.roleName, 'Role 1');
    expect(model.roles, isNull);
  });

  test('business profile reads roles as sent by the live API', () {
    final model = ProviderProfileModel.fromJson({
      'id': 1, 'is_employee': true,
      'employee_role': {'id': 2, 'name': 'test'},
      'roles': ['dashboard', 'profile', 'order'],
    });
    expect(model.roles, ['dashboard', 'profile', 'order']);
  });

  test('business profile of the owner has no role', () {
    final model = ProviderProfileModel.fromJson({'id': 1, 'is_employee': false, 'employee_role': null});
    expect(model.employeeRoleId, isNull);
    expect(model.roleName, isNull);
  });

  test('profile key alone grants profile edit and nothing else', () {
    final perm = ModulePermissionModel.fromRoles(['profile']);
    expect(perm.profile, isTrue);
    expect(perm.order, isFalse);
    expect(ModulePermissionModel.fromRoles(['order']).profile, isFalse);
  });
}
