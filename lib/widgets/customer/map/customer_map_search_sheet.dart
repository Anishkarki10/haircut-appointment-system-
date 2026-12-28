// Searches the shop list and nearby places before returning a selected result.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../utils/customer/customer_place_search.dart';
import '../../../model/shared/shop_model.dart';
import '../../../model/customer/map/customer_map_search_result.dart';

// Both customer screens open this same search sheet.
Future<CustomerMapSearchResult?> openCustomerSearch(
    BuildContext context, {
      required List<ShopModel> shops,
      required String initialQuery,
      bool isDemo = false,
    }) {
  // Open the bottom sheet and return its result to the caller.
  return showModalBottomSheet<CustomerMapSearchResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => CustomerMapSearchSheet(
      shops: shops, initialQuery: initialQuery, isDemo: isDemo,
    ),
  );
}

class CustomerMapSearchSheet extends StatefulWidget {
  const CustomerMapSearchSheet({super.key, required this.shops,
    required this.initialQuery, this.isDemo = false});

  final List<ShopModel> shops;
  final String initialQuery;
  final bool isDemo;

  @override
  State<CustomerMapSearchSheet> createState() => _CustomerMapSearchSheetState();
}

class _CustomerMapSearchSheetState extends State<CustomerMapSearchSheet> {
  late final TextEditingController searchController;
  // Reuse CustomerPlaceSearch from customer_place_search.dart.
  final placeSearch = CustomerPlaceSearch();
  Timer? debounce;
  int requestNumber = 0;
  String query = '';
  List<CustomerPlace> places = [];
  bool loading = false;
  bool failed = false;
  String errorMessage = '';
  bool closing = false;
  bool submitting = false;
  bool submittedNoResults = false;
  bool retrySubmission = false;
  String? historyKey;
  List<String> recent = [];
  static Future<void> historyWrites = Future<void>.value();

  // Loads the saved recent search terms.
  Future<void> loadRecent() async {
    try {
      await historyWrites;
      final prefs = await SharedPreferences.getInstance();
      if (!mounted || closing) return;
      setState(() => recent = prefs.getStringList(historyKey!) ?? []);
    } catch (_) {
      // Search still works if device storage is unavailable.
    }
  }

  // Saves the latest search term in recent history.
  void saveRecent(String value) {
    final key = historyKey;
    if (key == null) return;
    historyWrites = historyWrites.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        if (value.isEmpty) {
          await prefs.remove(key);
          return;
        }
        final previous = prefs.getStringList(key) ?? [];
        final values = [value, ...previous.where((item) =>
        normaliseSearch(item) != normaliseSearch(value))];
        await prefs.setStringList(key, values.take(5).toList());
      } catch (_) {
        // The local history is optional.
      }
    });
  }

  @override
  void initState() {
    super.initState();
    if (!widget.isDemo && Firebase.apps.isNotEmpty) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        historyKey = 'shop_search_history_$uid';
        unawaited(loadRecent());
      }
    }
    query = widget.initialQuery;
    searchController = TextEditingController(text: query);
    // Keep the initial query selected so it is easy to replace.
    searchController.selection = TextSelection(baseOffset: 0, extentOffset: query.length);
    if (query.trim().length >= 3) scheduleLookup(query);
  }

  List<ShopModel> get matches => findCustomerShops(widget.shops, query);

  // Local shop suggestions update instantly; online requests wait for typing to stop.
  void scheduleLookup(String value) {
    debounce?.cancel();
    final number = ++requestNumber;
    setState(() {
      query = value;
      retrySubmission = false;
      submitting = false;
      submittedNoResults = false;
      places = [];
      failed = false;
      errorMessage = '';
      loading = normaliseSearch(value).length >= 3;
    });
    if (!loading) return;
    debounce = Timer(const Duration(milliseconds: 900), () async {
      try {
        final results = await placeSearch.search(value);
        // A slower old response must never replace the newest suggestions.
        if (!mounted || closing || number != requestNumber) return;
        setState(() { places = results; loading = false; });
      } catch (error) {
        if (!mounted || closing || number != requestNumber) return;
        setState(() {
          failed = true;
          loading = false;
          errorMessage = error is StateError
              ? error.message.toString()
              : 'Place search failed. Try again.';
        });
      }
    });
  }

  void finish({ShopModel? shop, CustomerPlace? place}) {
    if (closing) return;
    closing = true;
    final term = query.trim();
    if (term.isNotEmpty && term.length <= 120) saveRecent(term);
    debounce?.cancel();
    // Close the keyboard before starting the next action.
    FocusScope.of(context).unfocus();
    Navigator.pop(context, CustomerMapSearchResult(query: query.trim(), shop: shop, place: place));
  }

  // Search works from the keyboard, search icon, or the typed-query row.
  Future<void> submit() async {
    if (closing || submitting) return;
    final value = searchController.text.trim();
    if (value.isEmpty) {
      finish();
      return;
    }
    final term = normaliseSearch(value);
    final local = findCustomerShops(widget.shops, value);
    final exactShops = local.where((shop) => normaliseSearch(shop.name) == term).toList();
    if (exactShops.length == 1) {
      finish(shop: exactShops.first);
      return;
    }
    if (exactShops.length > 1) {
      // Let users distinguish shops with the same name by address.
      finish();
      return;
    }

    // Address-only matches still allow an area search, e.g. Sukedhara.
    final names = local.where((shop) =>
        term.split(' ').every(normaliseSearch(shop.name).contains)).toList();
    if (names.isNotEmpty) {
      finish(shop: names.length == 1 ? names.first : null);
      return;
    }

    // Cancel the pending debounce and ignore any older in-flight response.
    debounce?.cancel();
    final number = ++requestNumber;
    final previousPlaces = normaliseSearch(query) == term ? places : <CustomerPlace>[];
    setState(() {
      query = value;
      submitting = true;
      submittedNoResults = false;
      loading = true;
      failed = false;
      errorMessage = '';
    });
    FocusScope.of(context).unfocus();
    try {
      final results = await placeSearch.searchSubmitted(value);
      if (!mounted || closing || number != requestNumber) return;
      // Prefer full geocoding; autocomplete remains a fallback for partial names.
      final candidates = results.isNotEmpty ? results : previousPlaces.isNotEmpty
          ? previousPlaces : await placeSearch.search(value);
      if (!mounted || closing || number != requestNumber) return;
      if (candidates.isNotEmpty) {
        finish(place: candidates.first);
        return;
      }
      if (local.length == 1) {
        finish(shop: local.first);
        return;
      }
      if (local.isNotEmpty) {
        finish();
        return;
      }
      setState(() {
        places = [];
        loading = false;
        submitting = false;
        submittedNoResults = true;
      });
    } catch (error) {
      if (!mounted || closing || number != requestNumber) return;
      if (previousPlaces.isNotEmpty) {
        finish(place: previousPlaces.first);
        return;
      }
      if (local.isNotEmpty) {
        finish(shop: local.length == 1 ? local.first : null);
        return;
      }
      setState(() {
        loading = false;
        submitting = false;
        retrySubmission = true;
        failed = true;
        errorMessage = error is StateError
            ? error.message.toString() : 'Place search failed. Try again.';
      });
    }
  }

  @override
  void dispose() {
    // Release the controllers and listeners when this object is disposed.
    debounce?.cancel();
    placeSearch.dispose();
    searchController.dispose();
    super.dispose();
  }

  Widget section(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
    child: Text(title, style: const TextStyle(fontSize: 12,
        fontWeight: FontWeight.w600, color: AppColors.secondary)),
  );

  // Displays a single selectable search result.
  Widget suggestion({required IconData icon, required String title,
    required String subtitle, required VoidCallback onTap}) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: CircleAvatar(backgroundColor: AppColors.selected,
          child: Icon(icon, color: AppColors.primary, size: 20)),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600)),
      subtitle: subtitle.isEmpty ? null : Text(subtitle, maxLines: 2,
          overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.secondary)),
      trailing: const Icon(Icons.north_west_rounded, size: 17, color: AppColors.secondary),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final shops = matches;
    final hasQuery = query.trim().isNotEmpty;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.96,
        child: Material(
          color: AppColors.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                const SizedBox(height: 10),
                Center(child: Container(width: 34, height: 4, decoration: BoxDecoration(
                    color: AppColors.border, borderRadius: BorderRadius.circular(4)))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 12, 8),
                  child: Row(children: [
                    IconButton(tooltip: 'Back', onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_rounded)),
                    Expanded(child: TextField(
                      controller: searchController,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onChanged: scheduleLookup,
                      onSubmitted: (_) => submit(),
                      decoration: InputDecoration(
                        hintText: 'Search shops or places',
                        prefixIcon: IconButton(
                            tooltip: 'Search',
                            onPressed: submitting ? null : submit,
                            icon: const Icon(Icons.search_rounded, color: AppColors.primary)),
                        suffixIcon: !hasQuery ? null : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () { searchController.clear(); scheduleLookup(''); },
                            icon: const Icon(Icons.close_rounded)),
                        filled: true, fillColor: AppColors.surface,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(28),
                            borderSide: const BorderSide(color: AppColors.border)),
                      ),
                    )),
                  ]),
                ),
                const Divider(height: 1, color: AppColors.border),
                if (!hasQuery && recent.isNotEmpty) ...[
                  Row(children: [
                    Expanded(child: section('Recent searches')),
                    TextButton(onPressed: () {
                      setState(() => recent = []);
                      saveRecent('');
                    }, child: const Text('Clear history')),
                  ]),
                  for (final text in recent)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.history, color: AppColors.primary),
                      title: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
                      onTap: () {
                        searchController.value = TextEditingValue(text: text,
                            selection: TextSelection.collapsed(offset: text.length));
                        scheduleLookup(text);
                        unawaited(submit());
                      },
                    ),
                ],
                if (hasQuery)
                  suggestion(icon: Icons.search_rounded,
                      title: 'Search for "${query.trim()}"',
                      subtitle: 'Find this shop or place on the map',
                      onTap: submit),
                if (widget.isDemo) section('Sample shops'),
                if (!hasQuery || shops.isNotEmpty)
                  suggestion(icon: Icons.search_rounded,
                      title: hasQuery ? 'Show all matching shops' : 'Show all shops',
                      subtitle: hasQuery ? '${shops.length} matching registered shops' : '',
                      onTap: finish),
                section(hasQuery ? 'Matching KapalTime shops' : 'Published shops'),
                if (shops.isEmpty)
                  section('No matching registered shops.'),
                for (final shop in shops)
                  suggestion(icon: Icons.content_cut_rounded, title: shop.name,
                      subtitle: shop.address, onTap: () => finish(shop: shop)),
                if (hasQuery) ...[
                  const Divider(color: AppColors.border),
                  section('Places · ${placeSearch.providerName}'),
                  if (normaliseSearch(query).length < 3 && !submitting && !submittedNoResults)
                    section('Type at least 3 characters for live suggestions, or press Search.'),
                  if (loading)
                    Padding(padding: const EdgeInsets.all(16),
                        child: Row(children: [const SizedBox(width: 18, height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2)),
                          const SizedBox(width: 12), Expanded(child: Text(submitting ? 'Opening location…' : 'Finding places…'))])),
                  if (failed)
                    ListTile(title: const Text('Place search unavailable'),
                        subtitle: Text('$errorMessage\nRegistered shop search still works.'),
                        trailing: TextButton(onPressed: () {
                          if (retrySubmission) {
                            unawaited(submit());
                          } else {
                            scheduleLookup(query);
                          }
                        },
                            child: const Text('Retry'))),
                  if (!loading && !failed && places.isEmpty && (submittedNoResults || normaliseSearch(query).length >= 3))
                    section('No places found. Try a longer or different name.'),
                  for (final place in places)
                    suggestion(icon: Icons.location_on_outlined, title: place.name,
                        subtitle: place.address, onTap: () => finish(place: place)),
                ],
                Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Text('Place queries are sent to ${placeSearch.providerName}. Map data © OpenStreetMap contributors.',
                        style: const TextStyle(fontSize: 11, color: AppColors.secondary))),
                if (placeSearch.usesGeoapify)
                  TextButton(onPressed: () async {
                    await launchUrl(Uri.parse('https://www.geoapify.com/'),
                        mode: LaunchMode.externalApplication);
                  }, child: const Text('Powered by Geoapify')),

              ],
            ),
          ),
        ),
      ),
    );
  }
}