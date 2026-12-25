import '../../core/api_client.dart';
import '../models/catalogue.dart';
import '../models/json.dart';

/// The public catalogue: every approved, live hall on the platform.
class CatalogueRepository {
  CatalogueRepository({required this.client});

  final ApiClient client;

  Future<HallPage> search(CatalogueFilter filter, {int page = 1, int pageSize = 12}) async {
    final json = await client.get('/api/public/halls', query: {
      ...filter.toQuery(),
      'page': page,
      'pageSize': pageSize,
    });
    return HallPage.fromJson(asMap(json));
  }

  Future<Hall> hall(String hallId) async {
    final json = await client.get('/api/public/halls/$hallId');
    return Hall.fromJson(asMap(json));
  }
}
