import 'json.dart';

class BookingHallRef {
  const BookingHallRef({required this.id, required this.name, this.city});

  final String id;
  final String name;
  final String? city;

  factory BookingHallRef.fromJson(Map<String, dynamic> json) => BookingHallRef(
        id: asString(json['id']),
        name: asString(json['name']),
        city: asStringOrNull(json['city']),
      );
}

class BookingCustomerRef {
  const BookingCustomerRef({
    required this.id,
    required this.name,
    this.email,
    this.phone,
    this.notes,
  });

  final String id;
  final String name;
  final String? email;
  final String? phone;
  final String? notes;

  factory BookingCustomerRef.fromJson(Map<String, dynamic> json) => BookingCustomerRef(
        id: asString(json['id']),
        name: asString(json['name']),
        email: asStringOrNull(json['email']),
        phone: asStringOrNull(json['phone']),
        notes: asStringOrNull(json['notes']),
      );
}

class BookingBusinessRef {
  const BookingBusinessRef({required this.id, required this.name, required this.slug});

  final String id;
  final String name;
  final String slug;

  factory BookingBusinessRef.fromJson(Map<String, dynamic> json) => BookingBusinessRef(
        id: asString(json['id']),
        name: asString(json['name']),
        slug: asString(json['slug']),
      );
}

/// One booking, as the tenant dashboard and the customer list both see it.
class Booking {
  const Booking({
    required this.id,
    required this.tenantId,
    required this.eventDate,
    required this.guestCount,
    required this.totalCents,
    required this.status,
    required this.createdAt,
    this.hall,
    this.customer,
    this.business,
    this.packageName,
    this.notes,
  });

  final String id;
  final String tenantId;
  final DateTime? eventDate;
  final int guestCount;
  final int totalCents;
  final String status;
  final DateTime? createdAt;
  final BookingHallRef? hall;
  final BookingCustomerRef? customer;
  final BookingBusinessRef? business;
  final String? packageName;
  final String? notes;

  bool get isPending => status == 'pending';
  bool get isConfirmed => status == 'confirmed';
  bool get isCancelled => status == 'cancelled';
  bool get isCompleted => status == 'completed';

  /// The statuses a booking may move to from here, mirroring the server rules.
  List<String> get nextStatuses {
    switch (status) {
      case 'pending':
        return const ['confirmed', 'cancelled'];
      case 'confirmed':
        return const ['completed', 'cancelled'];
      default:
        return const [];
    }
  }

  factory Booking.fromJson(Map<String, dynamic> json) {
    final package = json['package'];
    return Booking(
      id: asString(json['id']),
      tenantId: asString(json['tenantId']),
      eventDate: asDate(json['eventDate']),
      guestCount: asInt(json['guestCount']),
      totalCents: asInt(json['totalCents']),
      status: asString(json['status'], 'pending'),
      createdAt: asDate(json['createdAt']),
      hall: json['hall'] == null ? null : BookingHallRef.fromJson(asMap(json['hall'])),
      customer:
          json['customer'] == null ? null : BookingCustomerRef.fromJson(asMap(json['customer'])),
      business: json['tenant'] == null ? null : BookingBusinessRef.fromJson(asMap(json['tenant'])),
      packageName: package is Map ? asStringOrNull(package['name']) : null,
      notes: asStringOrNull(json['notes']),
    );
  }
}

class Customer {
  const Customer({
    required this.id,
    required this.name,
    this.email,
    this.phone,
    this.notes,
    this.createdAt,
  });

  final String id;
  final String name;
  final String? email;
  final String? phone;
  final String? notes;
  final DateTime? createdAt;

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
        id: asString(json['id']),
        name: asString(json['name']),
        email: asStringOrNull(json['email']),
        phone: asStringOrNull(json['phone']),
        notes: asStringOrNull(json['notes']),
        createdAt: asDate(json['createdAt']),
      );
}

class TeamMember {
  const TeamMember({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final String status;

  bool get isOwner => role == 'tenant_owner';

  factory TeamMember.fromJson(Map<String, dynamic> json) => TeamMember(
        id: asString(json['id']),
        name: asString(json['name']),
        email: asString(json['email']),
        role: asString(json['role']),
        status: asString(json['status']),
      );
}

class PendingInvite {
  const PendingInvite({required this.id, required this.email, required this.role, this.expiresAt});

  final String id;
  final String email;
  final String role;
  final DateTime? expiresAt;

  factory PendingInvite.fromJson(Map<String, dynamic> json) => PendingInvite(
        id: asString(json['id']),
        email: asString(json['email']),
        role: asString(json['role']),
        expiresAt: asDate(json['expiresAt']),
      );
}

class TenantOverview {
  const TenantOverview({
    required this.halls,
    required this.bookings,
    required this.customers,
    required this.gmvCents,
    required this.commissionCents,
    required this.commissionRate,
    required this.bookingsByStatus,
  });

  final int halls;
  final int bookings;
  final int customers;
  final int gmvCents;
  final int commissionCents;
  final double commissionRate;
  final Map<String, int> bookingsByStatus;

  factory TenantOverview.fromJson(Map<String, dynamic> json) {
    final statuses = <String, int>{};
    for (final row in asMapList(json['bookingsByStatus'])) {
      statuses[asString(row['status'])] = asInt(row['count']);
    }
    return TenantOverview(
      halls: asInt(json['halls']),
      bookings: asInt(json['bookings']),
      customers: asInt(json['customers']),
      gmvCents: asInt(json['gmvCents']),
      commissionCents: asInt(json['commissionCents']),
      commissionRate: asDouble(json['commissionRate']),
      bookingsByStatus: statuses,
    );
  }
}
