import 'json.dart';

class TenantSummary {
  const TenantSummary({
    required this.id,
    required this.name,
    required this.slug,
    required this.status,
    required this.city,
    required this.plan,
    required this.subscriptionStatus,
    required this.isLive,
    required this.halls,
    required this.memberships,
    required this.bookings,
    this.contactEmail,
    this.commissionRate = 0,
  });

  final String id;
  final String name;
  final String slug;
  final String status;
  final String city;
  final String plan;
  final String subscriptionStatus;
  final bool isLive;
  final int halls;
  final int memberships;
  final int bookings;
  final String? contactEmail;
  final double commissionRate;

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isSuspended => status == 'suspended';

  factory TenantSummary.fromJson(Map<String, dynamic> json) {
    final counts = asMap(json['counts']);
    return TenantSummary(
      id: asString(json['id']),
      name: asString(json['name']),
      slug: asString(json['slug']),
      status: asString(json['status']),
      city: asString(json['city']),
      plan: asString(json['plan']),
      subscriptionStatus: asString(json['subscriptionStatus']),
      isLive: asBool(json['isLive']),
      halls: asInt(counts['halls']),
      memberships: asInt(counts['memberships']),
      bookings: asInt(counts['bookings']),
      contactEmail: asStringOrNull(json['contactEmail']),
      commissionRate: asDouble(json['commissionRate']),
    );
  }
}

class PlanRevenue {
  const PlanRevenue({
    required this.code,
    required this.name,
    required this.nameAr,
    required this.subscribers,
    required this.mrrCents,
  });

  final String code;
  final String name;
  final String? nameAr;
  final int subscribers;
  final int mrrCents;

  String displayName(bool arabic) =>
      arabic && (nameAr?.isNotEmpty ?? false) ? nameAr! : name;

  factory PlanRevenue.fromJson(Map<String, dynamic> json) => PlanRevenue(
        code: asString(json['code']),
        name: asString(json['name']),
        nameAr: asStringOrNull(json['nameAr']),
        subscribers: asInt(json['subscribers']),
        mrrCents: asInt(json['mrrCents']),
      );
}

/// The platform overview: `GET /api/admin/analytics`.
class PlatformOverview {
  const PlatformOverview({
    required this.tenants,
    required this.halls,
    required this.bookings,
    required this.pendingBookings,
    required this.confirmedBookings,
    required this.cancelledBookings,
    required this.gmvCents,
    required this.commissionCents,
    required this.tenantsByStatus,
    required this.plans,
  });

  final int tenants;
  final int halls;
  final int bookings;
  final int pendingBookings;
  final int confirmedBookings;
  final int cancelledBookings;
  final int gmvCents;
  final int commissionCents;
  final Map<String, int> tenantsByStatus;
  final List<PlanRevenue> plans;

  factory PlatformOverview.fromJson(Map<String, dynamic> json) {
    final tenants = asMap(json['tenants']);
    final bookings = asMap(json['bookings']);
    final statuses = <String, int>{};
    asMap(tenants['byStatus']).forEach((key, value) => statuses[key] = asInt(value));
    return PlatformOverview(
      tenants: asInt(tenants['total']),
      halls: asInt(asMap(json['halls'])['total']),
      bookings: asInt(bookings['total']),
      pendingBookings: asInt(bookings['pending']),
      confirmedBookings: asInt(bookings['confirmed']),
      cancelledBookings: asInt(bookings['cancelled']),
      gmvCents: asInt(bookings['gmvCents']),
      commissionCents: asInt(bookings['commissionCents']),
      tenantsByStatus: statuses,
      plans: asMapList(json['plans']).map(PlanRevenue.fromJson).toList(),
    );
  }
}
