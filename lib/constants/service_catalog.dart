/// One service from the shared menu. [price] is the standard price; each
/// barber can set their own price instead (see [priceFor]).
class CatalogService {
  const CatalogService(this.id, this.name, this.minutes, this.price);
  final String id;
  final String name;
  final int minutes;
  final int price; // Nepali rupees
}

// Fixed until the admin side can edit it.
const serviceCatalog = [
  CatalogService('beard', 'Beard cut and trimming', 15, 250),
  CatalogService('facial_treatment', 'Facial treatment', 45, 1000),
  CatalogService('facial_wash', 'Facial wash', 20, 350),
  CatalogService('colouring', 'Hair colouring', 60, 1500),
  CatalogService('haircut', 'Haircut', 30, 500),
  CatalogService('styling', 'Hair styling', 20, 400),
  CatalogService('hair_wash', 'Hair wash', 15, 200),
  CatalogService('other_grooming', 'Other grooming services', 30, 350),
  CatalogService('shaving', 'Shaving', 20, 300),
];

// Limits for a barber's own price, the same as firestore.rules (validPrice).
const minServicePrice = 50;
const maxServicePrice = 20000;

// Limits for a service the salon adds itself, the same as firestore.rules
// (validOwnServices and validNewBooking).
const maxOwnServices = 20;
const maxOwnServiceName = 40;
const minServiceMinutes = 5;
const maxServiceMinutes = 180;
const maxOwnServicesPerBooking = 3;

/// True for a service the salon added itself, not one from [serviceCatalog].
bool isOwnService(String id) => id.startsWith('custom_');

/// A new id for a salon's own service. It comes from the time, so a deleted
/// service's id is never used again.
String newOwnServiceId() =>
    'custom_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';

/// How own services are saved: three maps that share the same ids.
Map<String, dynamic> ownServicesToMap(List<CatalogService> services) {
  return {
    'names': {for (final s in services) s.id: s.name},
    'minutes': {for (final s in services) s.id: s.minutes},
    'prices': {for (final s in services) s.id: s.price},
  };
}

/// Read saved own services, oldest first. Anything incomplete is skipped.
List<CatalogService> readOwnServices(Object? saved) {
  final services = <CatalogService>[];
  if (saved is! Map) return services;
  final names = saved['names'];
  final minutes = saved['minutes'];
  final prices = saved['prices'];
  if (names is! Map || minutes is! Map || prices is! Map) return services;

  for (final id in names.keys) {
    final name = names[id];
    final length = minutes[id];
    final price = prices[id];
    if (id is String && isOwnService(id) && name is String && length is int && price is int) {
      services.add(CatalogService(id, name, length, price));
    }
  }
  services.sort((a, b) => a.id.compareTo(b.id));
  return services;
}

/// The barber's own price for a service, or the standard price when they
/// have not set one. [prices] is {serviceId: rupees}.
int priceFor(CatalogService service, Map<String, int> prices) {
  return prices[service.id] ?? service.price;
}

/// "Rs. 1,000" style price.
String formatRupees(int amount) {
  final digits = amount.toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return 'Rs. $out';
}

/// Cheapest price among the chosen services, or null if none are chosen.
/// Uses the barber's own [prices] and [ownServices] when given.
int? startingPriceFor(List<String> serviceIds,
    [Map<String, int> prices = const {}, List<CatalogService> ownServices = const []]) {
  int? lowest;
  for (final s in [...serviceCatalog, ...ownServices]) {
    final price = priceFor(s, prices);
    if (serviceIds.contains(s.id) && (lowest == null || price < lowest)) lowest = price;
  }
  return lowest;
}
