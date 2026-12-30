// Used by Customer and barber · Booking and Edit Services.
// Looks up service names, durations and prices, including salon overrides.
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
// The longest booking the rules accept: nine half-hour blocks.
const maxBookingMinutes = 270;

/// True for a service the salon added itself, not one from [serviceCatalog].
bool isOwnService(String id) => id.startsWith('custom_');

/// Why these services can't go in one booking, or null when they can.
/// [durations] is the salon's own times, if it set any.
String? serviceLimitMessage(List<CatalogService> services, {Map<String, int> durations = const {}}) {
  if (services.where((s) => isOwnService(s.id)).length > maxOwnServicesPerBooking) {
    return 'Choose up to $maxOwnServicesPerBooking of the salon\'s own services per booking';
  }
  final minutes = services.fold(0, (int sum, s) => sum + minutesFor(s, durations));
  if (minutes > maxBookingMinutes) return 'One booking can be up to 4 hr 30 min long';
  return null;
}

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

/// How long the salon takes for a service, or the standard time when it
/// has not changed it. [durations] is {serviceId: minutes}.
int minutesFor(CatalogService service, Map<String, int> durations) {
  return durations[service.id] ?? service.minutes;
}

/// The lengths a salon can pick for a service: 5 to 180 minutes.
bool validServiceMinutes(int minutes) => minutes >= minServiceMinutes && minutes <= maxServiceMinutes;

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
