// Used by Customer · Booking Services and Booking Time.
// Carries the chosen services, cost and duration to the next booking step.
// Keeps the selected services and shop together before choosing a booking time.
import '../constants/service_catalog.dart';
import 'shop_model.dart';

// A booking selection is kept in memory until a real time slot is chosen.
// A null barber ID means the customer is happy with any suitable barber.
class CustomerBookingSelection {
  CustomerBookingSelection({this.preferredBarberId, this.sharedOnly = false})
      : _barberId = preferredBarberId;

  final String? preferredBarberId;
  // Older pending bookings can only be changed to shared services.
  final bool sharedOnly;
  String? _barberId;
  final List<String> _serviceIds = [];
  List<ShopModel> _barbers = [];

  String? get barberId => _barberId;
  List<String> get serviceIds => List.unmodifiable(_serviceIds);
  List<ShopModel> get barbers => List.unmodifiable(_barbers);

  ShopModel? get selectedBarber {
    for (final barber in _barbers) {
      if (barber.placeId == _barberId) return barber;
    }
    return null;
  }

  // The shared menu plus every listed salon's own services.
  List<CatalogService> get _allServices => [
    ...serviceCatalog,
    for (final barber in _barbers) ...barber.ownServices,
  ];

  // One barber must offer every selected service, not just one of them.
  bool offersSelection(ShopModel barber) {
    return _serviceIds.every((id) => barber.services.contains(id));
  }

  List<ShopModel> get matchingBarbers => [
    for (final barber in _barbers)
      if (offersSelection(barber)) barber,
  ];

  List<ShopModel> get candidateBarbers => [
    for (final barber in matchingBarbers)
      if (_barberId == null || barber.placeId == _barberId) barber,
  ];

  // Read only published, accepting listings with real catalog services.
  // Return a message if a refresh changes the customer's selection.
  String? replaceShops(List<ShopModel> shops) {
    final seen = <String>{};
    _barbers = [
      for (final shop in shops)
        if (shop.acceptingClients &&
            shop.placeId.isNotEmpty &&
            shop.offeredServices.isNotEmpty &&
            seen.add(shop.placeId))
          shop,
    ];
    _barbers.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    String? message;
    if (_barberId != null && selectedBarber == null) {
      _barberId = null;
      message = 'The selected barber is not currently listed. Choose another barber.';
    }
    if (_serviceIds.isNotEmpty && candidateBarbers.isEmpty) {
      _serviceIds.clear();
      message = 'The offered services changed. Please select your services again.';
    }
    // A salon may have made its own service longer since it was selected.
    final limit = serviceLimitMessage(selectedServices, durations: _durations);
    if (limit != null) {
      _serviceIds.clear();
      message = '$limit. Please select your services again.';
    }
    return message;
  }

  // Repeat a completed visit using today's menu, never the old price or slot.
  // Keep the full service combination or ask the customer to choose again.
  String? prefillServices(List<String> ids) {
    clearServices();
    // Apply the same restriction to prefilled and manually selected services.
    if (sharedOnly && ids.any(isOwnService)) {
      return 'Choose shared services to change this pending appointment.';
    }
    final unique = ids.toSet();
    if (unique.isEmpty || unique.length != ids.length ||
        !unique.every((id) => _allServices.any((s) => s.id == id))) {
      return 'Some previous services are no longer listed. Choose your services again.';
    }
    final compatible = _barbers.where((b) => unique.every(b.services.contains));
    if (compatible.isEmpty) {
      return 'No barber currently offers all your previous services. Choose your services again.';
    }
    final limit = serviceLimitMessage([
      for (final service in _allServices)
        if (unique.contains(service.id)) service,
    ], durations: _durations);
    if (limit != null) return '$limit. Choose your services again.';
    String? message;
    if (_barberId != null && !compatible.any((b) => b.placeId == _barberId)) {
      _barberId = null;
      message = 'Your previous barber no longer offers all these services. Choose another barber or any available barber.';
    }
    _serviceIds.addAll(ids);
    return message;
  }

  // The menu comes from one barber, or from all currently published barbers.
  // A salon's own services show once that salon is chosen. A selected one
  // always stays in the list, so it can be removed again.
  List<CatalogService> get availableServices => [
    for (final service in serviceCatalog)
      if (_barbers.any((barber) =>
      (_barberId == null || barber.placeId == _barberId) &&
          barber.services.contains(service.id)))
        service,
    for (final barber in _barbers)
      for (final service in barber.ownServices)
        if (_serviceIds.contains(service.id) ||
            (!sharedOnly && barber.placeId == _barberId && barber.services.contains(service.id)))
          service,
  ];

  List<CatalogService> get selectedServices => [
    for (final service in _allServices)
      if (_serviceIds.contains(service.id)) service,
  ];

  // Why a service can't be added now, or null when it can be ticked.
  String? blockedReason(String id) {
    if (_serviceIds.contains(id)) return null;
    final matches = availableServices.where((service) => service.id == id);
    if (matches.isEmpty || !candidateBarbers.any((barber) => barber.services.contains(id))) {
      return 'No barber offers this combination';
    }
    return serviceLimitMessage([...selectedServices, matches.first], durations: _durations);
  }

  // Checks whether the service selection can be changed.
  bool canToggleService(String id) => blockedReason(id) == null;

  // Adds or removes a service from the booking.
  bool toggleService(String id) {
    if (_serviceIds.remove(id)) return true;
    if (!canToggleService(id)) return false;
    _serviceIds.add(id);
    return true;
  }

  // Selects an available shop for the chosen services.
  bool selectBarber(String? id) {
    if (id != null && !matchingBarbers.any((barber) => barber.placeId == id)) {
      return false;
    }
    _barberId = id;
    return true;
  }

  // Clears the current service selection.
  void clearServices() => _serviceIds.clear();

  // What one salon charges for the selected services, at its own prices.
  int priceAt(ShopModel barber) {
    int total = 0;
    for (final service in selectedServices) {
      total += barber.priceOf(service);
    }
    return total;
  }

  // The price shown next to a service: the chosen salon's price, or the
  // lowest price among salons offering it when any salon is fine.
  int servicePrice(CatalogService service) {
    final chosen = selectedBarber;
    if (chosen != null) return chosen.priceOf(service);
    int? lowest;
    for (final barber in _barbers) {
      if (!barber.services.contains(service.id)) continue;
      final price = barber.priceOf(service);
      if (lowest == null || price < lowest) lowest = price;
    }
    return lowest ?? service.price;
  }

  // True when no salon is chosen and salons charge different prices for it.
  bool servicePriceVaries(CatalogService service) {
    if (selectedBarber != null) return false;
    final prices = <int>{};
    for (final barber in _barbers) {
      if (barber.services.contains(service.id)) prices.add(barber.priceOf(service));
    }
    return prices.length > 1;
  }

  // The chosen salon's total. With any salon, the cheapest matching salon's
  // total; the booking itself is charged at the salon of the chosen time.
  int get totalPrice {
    final chosen = selectedBarber;
    if (chosen != null) return priceAt(chosen);
    int? lowest;
    for (final barber in candidateBarbers) {
      final price = priceAt(barber);
      if (lowest == null || price < lowest) lowest = price;
    }
    if (lowest != null) return lowest;
    int total = 0;
    for (final service in selectedServices) {
      total += service.price;
    }
    return total;
  }

  // True when no salon is chosen and matching salons have different totals.
  bool get totalPriceVaries {
    if (selectedBarber != null) return false;
    final totals = <int>{};
    for (final barber in candidateBarbers) {
      totals.add(priceAt(barber));
    }
    return totals.length > 1;
  }

  // The chosen salon's own service times (none when any salon is fine).
  Map<String, int> get _durations => selectedBarber?.durations ?? const {};

  // How long a service takes: at the chosen salon, or the shortest and
  // longest among salons offering it when any salon is fine.
  (int, int) serviceMinutes(CatalogService service) {
    final chosen = selectedBarber;
    if (chosen != null) {
      final minutes = chosen.minutesOf(service);
      return (minutes, minutes);
    }
    final all = [
      for (final barber in _barbers)
        if (barber.services.contains(service.id)) barber.minutesOf(service),
    ]..sort();
    if (all.isEmpty) return (service.minutes, service.minutes);
    return (all.first, all.last);
  }

  // The same for all selected services together.
  (int, int) get totalMinutesRange {
    final chosen = selectedBarber;
    if (chosen != null) {
      final minutes = chosen.totalMinutesFor(serviceIds);
      return (minutes, minutes);
    }
    final all = [for (final barber in candidateBarbers) barber.totalMinutesFor(serviceIds)]..sort();
    if (all.isNotEmpty) return (all.first, all.last);
    final standard = selectedServices.fold(0, (int sum, s) => sum + s.minutes);
    return (standard, standard);
  }

  // The shortest total; each time slot then shows its own salon's length.
  int get totalMinutes => totalMinutesRange.$1;

  bool get canContinue => _serviceIds.isNotEmpty && candidateBarbers.isNotEmpty;
}
