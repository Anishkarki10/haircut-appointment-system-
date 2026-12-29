// Used by Customer and barber · Discover, Map and Shop Profile.
// Reads a shop listing and resolves its services, prices and photo.
import 'dart:convert';
import 'dart:typed_data';

import '../constants/service_catalog.dart';

// Shop data passed between discover, filters and shop details.
// One shop. Every card on the screen is made from this class.
class ShopModel {
  // For published shops this is the barber UID, used for favourites/bookings.
  String placeId;
  String name;
  String barberName; // Public name from the existing shop listing.
  String address;
  double latitude;
  double longitude;
  String imageUrl;
  Uint8List? shopPhoto; // Compressed photo from the public shop document.
  double rating;
  int reviewCount;

  // These come from YOUR database (not Google), so they can be missing.
  // The "?" means the value is allowed to be empty (null).
  int? startingPrice;
  String? crowdLevel;
  String? nextSlot;

  // The service IDs the barber chose from the shared catalog.
  List<String> services;
  // The barber's own prices, e.g. {'haircut': 800}. Others use the catalog price.
  Map<String, int> prices;
  // The salon's own times, e.g. {'haircut': 45}. Others take the standard time.
  Map<String, int> durations;
  // Services the salon added itself and offers now.
  List<CatalogService> ownServices;
  bool acceptingClients;
  // US96: the salon's public number (+977...), or '' if it doesn't share one.
  String phone;

  bool isFavourite;

  ShopModel({
    required this.placeId,
    required this.name,
    this.barberName = "",
    required this.address,
    required this.latitude,
    required this.longitude,
    this.imageUrl = "",
    this.shopPhoto,
    this.rating = 0,
    this.reviewCount = 0,
    this.startingPrice,
    this.crowdLevel,
    this.nextSlot,
    this.isFavourite = false,
    this.services = const [],
    this.prices = const {},
    this.durations = const {},
    this.ownServices = const [],
    this.acceptingClients = true,
    this.phone = '',
  });

  // A shop a barber published from the app (Firestore `shops/{barberId}`).
  factory ShopModel.fromFirestore(String barberId, Map<String, dynamic> map) {
    return ShopModel(
      placeId: barberId,
      name: map['shopName'] as String? ?? '',
      barberName: map['barberName'] as String? ?? '',
      address: map['address'] as String? ?? '',
      latitude: (map['latitude'] as num? ?? 0).toDouble(),
      longitude: (map['longitude'] as num? ?? 0).toDouble(),
      startingPrice: (map['startingPrice'] as num?)?.toInt(),
      shopPhoto: readShopPhoto(map['shopPhoto']),
      services: readServices(map['services']),
      prices: readPrices(map['prices']),
      durations: readPrices(map['durations']),
      ownServices: readOwnServices(map['ownServices']),
      acceptingClients: map['acceptingClients'] == true,
      phone: map['phone'] as String? ?? '',
    );
  }

  // A damaged or missing photo should never stop the shop list from loading.
  static Uint8List? readShopPhoto(dynamic value) {
    if (value is! String || value.isEmpty || value.length > 218456) {
      return null;
    }
    try {
      final bytes = base64Decode(value);
      return bytes.length <= 160 * 1024 ? bytes : null;
    } on FormatException {
      return null;
    }
  }

  // Published services: the shared ones first, then the salon's own.
  List<CatalogService> get offeredServices => [
    for (final service in [...serviceCatalog, ...ownServices])
      if (services.contains(service.id)) service,
  ];

  // What this barber charges for a service: their own price or the catalog price.
  // For the salon's own services, use this listing's details: [service] may be
  // an older copy from before the salon changed it.
  int priceOf(CatalogService service) {
    for (final own in ownServices) {
      if (own.id == service.id) return own.price;
    }
    return priceFor(service, prices);
  }

  int minutesOf(CatalogService service) {
    for (final own in ownServices) {
      if (own.id == service.id) return own.minutes;
    }
    return minutesFor(service, durations);
  }

  // How long these services take here, at this salon's own times.
  int totalMinutesFor(List<String> serviceIds) {
    var total = 0;
    for (final service in [...serviceCatalog, ...ownServices]) {
      if (serviceIds.contains(service.id)) total += minutesOf(service);
    }
    return total;
  }

  // Show this barber's haircut price only if this shop offers haircuts.
  int? get haircutPrice {
    if (!services.contains('haircut')) return null;
    for (final service in serviceCatalog) {
      if (service.id == 'haircut') return priceOf(service);
    }
    return null;
  }

  // The backend still stores the cheapest price. Display a haircut first,
  // otherwise use the cheapest offered service, never an obsolete price.
  int? get displayPrice => haircutPrice ?? startingPriceFor(services, prices, ownServices);

  String get priceLabel {
    final price = displayPrice;
    if (price == null) return 'Services not listed';
    return haircutPrice != null
        ? 'Haircut · ${formatRupees(price)}'
        : 'From ${formatRupees(price)}';
  }

  // US96: the number as customers read it, e.g. "+977 9812345678".
  String get phoneLabel => phone.startsWith('+977') ? '+977 ${phone.substring(4)}' : phone;

  // Older shop documents have no prices. Anything that is not a whole number
  // is ignored, so a bad value falls back to the catalog price.
  static Map<String, int> readPrices(dynamic value) {
    final prices = <String, int>{};
    if (value is Map) {
      for (final entry in value.entries) {
        if (entry.key is String && entry.value is int) prices[entry.key as String] = entry.value as int;
      }
    }
    return prices;
  }

  // Older shop documents may not have a service list yet.
  static List<String> readServices(dynamic value) {
    if (value is! List) return [];
    return value.whereType<String>().toList();
  }

  // Turns the JSON from your Node.js API into a ShopModel.
  // The names inside [" "] must match what your backend sends.
  factory ShopModel.fromJson(Map<String, dynamic> json) {
    return ShopModel(
      placeId: json["placeId"],
      name: json["name"],
      barberName: json["barberName"] as String? ?? "",
      address: json["address"],
      latitude: (json["latitude"] ?? 0).toDouble(),
      longitude: (json["longitude"] ?? 0).toDouble(),
      imageUrl: json["imageUrl"] ?? "",
      rating: (json["rating"] ?? 0).toDouble(),
      reviewCount: json["reviewCount"] ?? 0,
      startingPrice: json["startingPrice"],
      crowdLevel: json["crowdLevel"],
      nextSlot: json["nextSlot"],
      isFavourite: json["isFavourite"] ?? false,
      services: readServices(json["services"]),
      acceptingClients: json['acceptingClients'] as bool? ?? true,
    );
  }
}
