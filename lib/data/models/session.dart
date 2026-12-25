import 'json.dart';

class User {
  const User({
    required this.id,
    required this.email,
    required this.name,
    this.phone,
    required this.isPlatformAdmin,
  });

  final String id;
  final String email;
  final String name;
  final String? phone;
  final bool isPlatformAdmin;

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: asString(json['id']),
        email: asString(json['email']),
        name: asString(json['name']),
        phone: asStringOrNull(json['phone']),
        isPlatformAdmin: asBool(json['isPlatformAdmin']),
      );
}

class Entitlements {
  const Entitlements({
    required this.tenantId,
    required this.tenantStatus,
    required this.planCode,
    required this.planName,
    required this.subscriptionStatus,
    required this.period,
    required this.features,
    required this.maxHalls,
    required this.maxEmployees,
    required this.isLive,
    required this.isPubliclyLive,
    this.currentPeriodEnd,
  });

  final String tenantId;
  final String tenantStatus;
  final String planCode;
  final String planName;
  final String subscriptionStatus;
  final String period;
  final List<String> features;
  final int maxHalls;
  final int maxEmployees;
  final bool isLive;
  final bool isPubliclyLive;
  final DateTime? currentPeriodEnd;

  bool has(String feature) => features.contains(feature);

  factory Entitlements.fromJson(Map<String, dynamic> json) => Entitlements(
        tenantId: asString(json['tenantId']),
        tenantStatus: asString(json['tenantStatus']),
        planCode: asString(json['planCode']),
        planName: asString(json['planName']),
        subscriptionStatus: asString(json['subscriptionStatus']),
        period: asString(json['period']),
        features: asStringList(json['features']),
        maxHalls: asInt(json['maxHalls']),
        maxEmployees: asInt(json['maxEmployees']),
        isLive: asBool(json['isLive']),
        isPubliclyLive: asBool(json['isPubliclyLive']),
        currentPeriodEnd: asDate(json['currentPeriodEnd']),
      );
}

class Membership {
  const Membership({
    required this.tenantId,
    required this.tenantName,
    required this.tenantSlug,
    required this.tenantStatus,
    required this.role,
    required this.status,
    this.plan,
    this.entitlements,
  });

  final String tenantId;
  final String tenantName;
  final String tenantSlug;
  final String tenantStatus;
  final String role;
  final String status;
  final String? plan;
  final Entitlements? entitlements;

  bool get isOwner => role == 'tenant_owner';
  bool get isManager => role == 'tenant_manager';
  bool get isStaff => role == 'tenant_staff';

  /// Mirrors the server's RBAC matrix for the things this client can do.
  bool get canManageHalls => isOwner || isManager;
  bool get canManageBookings => isOwner || isManager;
  bool get canChangeBookingStatus => isOwner || isManager || isStaff;
  bool get canManageMembers => isOwner;
  bool get canEditBusiness => isOwner;

  factory Membership.fromJson(Map<String, dynamic> json) => Membership(
        tenantId: asString(json['tenantId']),
        tenantName: asString(json['tenantName']),
        tenantSlug: asString(json['tenantSlug']),
        tenantStatus: asString(json['tenantStatus']),
        role: asString(json['role']),
        status: asString(json['status']),
        plan: asStringOrNull(json['plan']),
        entitlements: json['entitlements'] == null
            ? null
            : Entitlements.fromJson(asMap(json['entitlements'])),
      );
}

/// A signed-in person plus the businesses they can reach.
class Session {
  const Session({
    required this.token,
    required this.user,
    required this.memberships,
  });

  final String token;
  final User user;
  final List<Membership> memberships;

  bool get isPlatformAdmin => user.isPlatformAdmin;
  bool get hasBusinesses => memberships.isNotEmpty;

  factory Session.fromJson(Map<String, dynamic> json) => Session(
        token: asString(json['token']),
        user: User.fromJson(asMap(json['user'])),
        memberships: asMapList(json['memberships']).map(Membership.fromJson).toList(),
      );
}
