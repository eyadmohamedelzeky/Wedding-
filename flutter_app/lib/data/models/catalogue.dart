import 'json.dart';

class HallBusiness {
  const HallBusiness({
    required this.id,
    required this.name,
    required this.nameAr,
    required this.slug,
  });

  final String id;
  final String name;
  final String? nameAr;
  final String slug;

  String displayName(bool arabic) =>
      arabic && (nameAr?.isNotEmpty ?? false) ? nameAr! : name;

  factory HallBusiness.fromJson(Map<String, dynamic> json) => HallBusiness(
        id: asString(json['id']),
        name: asString(json['name']),
        nameAr: asStringOrNull(json['nameAr']),
        slug: asString(json['slug']),
      );
}

class HallPackage {
  const HallPackage({
    required this.id,
    required this.name,
    required this.nameAr,
    required this.priceCents,
    required this.guestCapacity,
    required this.inclusions,
    required this.inclusionsAr,
  });

  final String id;
  final String name;
  final String? nameAr;
  final int priceCents;
  final int guestCapacity;
  final List<String> inclusions;
  final List<String> inclusionsAr;

  String displayName(bool arabic) =>
      arabic && (nameAr?.isNotEmpty ?? false) ? nameAr! : name;

  List<String> displayInclusions(bool arabic) =>
      arabic && inclusionsAr.isNotEmpty ? inclusionsAr : inclusions;

  factory HallPackage.fromJson(Map<String, dynamic> json) => HallPackage(
        id: asString(json['id']),
        name: asString(json['name']),
        nameAr: asStringOrNull(json['nameAr']),
        priceCents: asInt(json['priceCents']),
        guestCapacity: asInt(json['guestCapacity']),
        inclusions: asStringList(json['inclusions']),
        inclusionsAr: asStringList(json['inclusionsAr']),
      );
}

class HallService {
  const HallService({
    required this.id,
    required this.name,
    required this.nameAr,
    required this.priceCents,
    required this.unit,
  });

  final String id;
  final String name;
  final String? nameAr;
  final int priceCents;
  final String unit;

  String displayName(bool arabic) =>
      arabic && (nameAr?.isNotEmpty ?? false) ? nameAr! : name;

  factory HallService.fromJson(Map<String, dynamic> json) => HallService(
        id: asString(json['id']),
        name: asString(json['name']),
        nameAr: asStringOrNull(json['nameAr']),
        priceCents: asInt(json['priceCents']),
        unit: asString(json['unit'], 'per_event'),
      );
}

class HallOffer {
  const HallOffer({
    required this.id,
    required this.title,
    required this.titleAr,
    required this.description,
    required this.descriptionAr,
    required this.discountPercent,
    required this.active,
    this.startsAt,
    this.endsAt,
  });

  final String id;
  final String title;
  final String? titleAr;
  final String? description;
  final String? descriptionAr;
  final int discountPercent;
  final bool active;
  final DateTime? startsAt;
  final DateTime? endsAt;

  String displayTitle(bool arabic) =>
      arabic && (titleAr?.isNotEmpty ?? false) ? titleAr! : title;

  String? displayDescription(bool arabic) =>
      arabic && (descriptionAr?.isNotEmpty ?? false) ? descriptionAr : description;

  factory HallOffer.fromJson(Map<String, dynamic> json) => HallOffer(
        id: asString(json['id']),
        title: asString(json['title']),
        titleAr: asStringOrNull(json['titleAr']),
        description: asStringOrNull(json['description']),
        descriptionAr: asStringOrNull(json['descriptionAr']),
        discountPercent: asInt(json['discountPercent']),
        active: asBool(json['active'], true),
        startsAt: asDate(json['startsAt']),
        endsAt: asDate(json['endsAt']),
      );
}

class Hall {
  const Hall({
    required this.id,
    required this.name,
    required this.nameAr,
    required this.city,
    required this.cityAr,
    required this.capacity,
    required this.basePriceCents,
    required this.description,
    required this.descriptionAr,
    required this.amenities,
    required this.amenitiesAr,
    this.status = 'published',
    this.business,
    this.packages = const [],
    this.services = const [],
    this.offers = const [],
  });

  final String id;
  final String name;
  final String? nameAr;
  final String city;
  final String? cityAr;
  final int capacity;
  final int basePriceCents;
  final String description;
  final String? descriptionAr;
  final List<String> amenities;
  final List<String> amenitiesAr;

  /// 'published' or 'draft'. The public catalogue only ever returns published
  /// halls; the tenant list returns both.
  final String status;
  final HallBusiness? business;
  final List<HallPackage> packages;
  final List<HallService> services;
  final List<HallOffer> offers;

  String displayName(bool arabic) =>
      arabic && (nameAr?.isNotEmpty ?? false) ? nameAr! : name;

  String displayCity(bool arabic) =>
      arabic && (cityAr?.isNotEmpty ?? false) ? cityAr! : city;

  String displayDescription(bool arabic) =>
      arabic && (descriptionAr?.isNotEmpty ?? false) ? descriptionAr! : description;

  List<String> displayAmenities(bool arabic) =>
      arabic && amenitiesAr.isNotEmpty ? amenitiesAr : amenities;

  factory Hall.fromJson(Map<String, dynamic> json) => Hall(
        id: asString(json['id']),
        name: asString(json['name']),
        nameAr: asStringOrNull(json['nameAr']),
        city: asString(json['city']),
        cityAr: asStringOrNull(json['cityAr']),
        capacity: asInt(json['capacity']),
        basePriceCents: asInt(json['basePriceCents']),
        description: asString(json['description']),
        descriptionAr: asStringOrNull(json['descriptionAr']),
        amenities: asStringList(json['amenities']),
        amenitiesAr: asStringList(json['amenitiesAr']),
        status: asString(json['status'], 'published'),
        business: json['tenant'] == null ? null : HallBusiness.fromJson(asMap(json['tenant'])),
        packages: asMapList(json['packages']).map(HallPackage.fromJson).toList(),
        services: asMapList(json['services']).map(HallService.fromJson).toList(),
        offers: asMapList(json['offers']).map(HallOffer.fromJson).toList(),
      );
}

class HallPage {
  const HallPage({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  final List<Hall> items;
  final int total;
  final int page;
  final int pageSize;

  bool get hasMore => page * pageSize < total;

  factory HallPage.fromJson(Map<String, dynamic> json) => HallPage(
        items: asMapList(json['items']).map(Hall.fromJson).toList(),
        total: asInt(json['total']),
        page: asInt(json['page'], 1),
        pageSize: asInt(json['pageSize'], 12),
      );
}

/// The filters the public catalogue accepts.
class CatalogueFilter {
  const CatalogueFilter({this.city, this.minCapacity, this.date, this.search});

  final String? city;
  final int? minCapacity;
  final DateTime? date;
  final String? search;

  Map<String, dynamic> toQuery() => {
        'city': city,
        'capacity': minCapacity,
        'date': date == null
            ? null
            : '${date!.year.toString().padLeft(4, '0')}-'
                '${date!.month.toString().padLeft(2, '0')}-'
                '${date!.day.toString().padLeft(2, '0')}',
        'q': search,
      };

  CatalogueFilter copyWith({
    String? city,
    int? minCapacity,
    DateTime? date,
    String? search,
    bool clearCity = false,
    bool clearCapacity = false,
    bool clearDate = false,
    bool clearSearch = false,
  }) =>
      CatalogueFilter(
        city: clearCity ? null : (city ?? this.city),
        minCapacity: clearCapacity ? null : (minCapacity ?? this.minCapacity),
        date: clearDate ? null : (date ?? this.date),
        search: clearSearch ? null : (search ?? this.search),
      );

  bool get isEmpty =>
      city == null && minCapacity == null && date == null && search == null;
}
