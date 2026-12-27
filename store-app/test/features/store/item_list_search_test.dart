import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/features/store/domain/repositories/store_repository.dart';

class _FakeApi extends GetxService implements ApiClient {
  String? uri;
  @override
  Future<Response> getData(String uri, {Map<String, dynamic>? query, Map<String, String>? headers, bool handleError = true}) async {
    this.uri = uri;
    return const Response(statusCode: 500);
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<Map<String, String>> query(String search, {int? categoryId}) async {
    final _FakeApi api = _FakeApi();
    await StoreRepository(apiClient: api).getItemList(offset: '1', type: 'all', search: search, categoryId: categoryId);
    return Uri.parse('https://x.test${api.uri}').queryParameters;
  }

  test('without a category the search text is sent as typed', () async {
    final Map<String, String> params = await query('napa');
    expect(params['search'], 'napa');
    expect(params.containsKey('category_id'), isFalse);
  });

  test('a category is sent when given, as before', () async {
    expect((await query('', categoryId: 0))['category_id'], '0');
    expect((await query('', categoryId: 5))['category_id'], '5');
  });

  test('symbols in the search text survive the request', () async {
    expect((await query('cold & flu'))['search'], 'cold & flu');
    expect((await query('a+b'))['search'], 'a+b');
    expect((await query('napa 500'))['search'], 'napa 500');
  });
}
