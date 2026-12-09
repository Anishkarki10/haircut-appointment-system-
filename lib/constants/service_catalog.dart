/// One service from the shared menu. Prices are set by the Super Admin, so
/// barbers can only choose which ones they offer.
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
int? startingPriceFor(List<String> serviceIds) {
  int? lowest;
  for (final s in serviceCatalog) {
    if (serviceIds.contains(s.id) && (lowest == null || s.price < lowest)) lowest = s.price;
  }
  return lowest;
}
