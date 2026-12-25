import '../../core/api_client.dart';
import '../models/admin.dart';
import '../models/json.dart';

/// The platform admin surface: every business, and the platform totals.
class AdminRepository {
  AdminRepository({required this.client});

  final ApiClient client;

  Future<List<TenantSummary>> tenants() async {
    final json = await client.get('/api/admin/tenants');
    return asMapList(asMap(json)['tenants']).map(TenantSummary.fromJson).toList();
  }

  Future<PlatformOverview> overview() async {
    final json = await client.get('/api/admin/analytics');
    return PlatformOverview.fromJson(asMap(json));
  }

  /// [action] is one of approve, reject, suspend, activate.
  Future<void> tenantAction(String tenantId, String action) async {
    await client.post('/api/admin/tenants/$tenantId/$action');
  }
}
