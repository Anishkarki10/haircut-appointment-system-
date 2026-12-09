// Shop data passed between discover, filters and shop details.
// One shop. Every card on the screen is made from this class.
class ShopModel {
  // These come from Google Maps (through your Node.js backend)
  String placeId; // Google's unique id for the shop - use it for favourites/bookings
  String name;
  String address;
  double latitude;
  double longitude;
  String imageUrl;
  double rating;
  int reviewCount;

  // These come from YOUR database (not Google), so they can be missing.
  // The "?" means the value is allowed to be empty (null).
  int? startingPrice;
  String? crowdLevel;
  String? nextSlot;

  // The service IDs the barber chose from the shared catalog.
  List<String> services;

  bool isFavourite;

  ShopModel({
    required this.placeId,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.imageUrl = "",
    this.rating = 0,
    this.reviewCount = 0,
    this.startingPrice,
    this.crowdLevel,
    this.nextSlot,
    this.isFavourite = false,
    this.services = const [],
  });

  // A shop a barber published from the app (Firestore `shops/{barberId}`).
  factory ShopModel.fromFirestore(String barberId, Map<String, dynamic> map) {
    return ShopModel(
      placeId: barberId,
      name: map['shopName'] as String? ?? '',
      address: map['address'] as String? ?? '',
      latitude: (map['latitude'] as num? ?? 0).toDouble(),
      longitude: (map['longitude'] as num? ?? 0).toDouble(),
      startingPrice: (map['startingPrice'] as num?)?.toInt(),
      services: readServices(map['services']),
    );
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
    );
  }
}
