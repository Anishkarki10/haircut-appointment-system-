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
/// Uses the barber's own [prices] when given.
int? startingPriceFor(List<String> serviceIds, [Map<String, int> prices = const {}]) {
  int? lowest;
  for (final s in serviceCatalog) {
    final price = priceFor(s, prices);
    if (serviceIds.contains(s.id) && (lowest == null || price < lowest)) lowest = price;
  }
  return lowest;
}
