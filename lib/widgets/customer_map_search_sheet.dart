import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'shop_model.dart';

// Match the saved shop name or address in both the sheet and the map.
bool matchesMapSearch(ShopModel shop, String query) {
  final words = query.trim().toLowerCase().split(RegExp(r'\s+'));
  final text = '${shop.name} ${shop.address}'.toLowerCase();
  return words.every((word) => text.contains(word));
}

// Return either a chosen shop or the text the customer wants to search for.
class MapSearchResult {
  const MapSearchResult({required this.query, this.shop});

  final String query;
  final ShopModel? shop;
}

class MapSearchSheet extends StatefulWidget {
  const MapSearchSheet({
    super.key,
    required this.shops,
    required this.initialQuery,
    required this.isDemo,
  });

  final List<ShopModel> shops;
  final String initialQuery;
  final bool isDemo;

  @override
  State<MapSearchSheet> createState() => _MapSearchSheetState();
}

class _MapSearchSheetState extends State<MapSearchSheet> {
  late final TextEditingController searchController;
  String query = '';

  @override
  void initState() {
    super.initState();
    query = widget.initialQuery;
    searchController = TextEditingController(text: query);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // Suggestions change immediately while the customer is typing.
  List<ShopModel> get matches {
    return widget.shops.where((shop) => matchesMapSearch(shop, query)).toList();
  }

  void clearText() {
    searchController.clear();
    setState(() => query = '');
  }

  void submit([ShopModel? shop]) {
    Navigator.pop(context, MapSearchResult(query: query, shop: shop));
  }

  // A rounded search field keeps the layout close to the map search bar.
  Widget searchField() {
    return TextField(
      controller: searchController,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onChanged: (value) => setState(() => query = value),
      onSubmitted: (_) => submit(),
      decoration: InputDecoration(
        hintText: 'Shop name or area',
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
        suffixIcon: query.isEmpty ? null : IconButton(
          tooltip: 'Clear text',
          onPressed: clearText,
          icon: const Icon(Icons.close_rounded),
        ),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  // Each result uses the actual shop details, not online place suggestions.
  Widget shopRow(ShopModel shop) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: const CircleAvatar(
        backgroundColor: AppColors.avatar,
        child: Icon(Icons.location_on_outlined, color: AppColors.primary),
      ),
      title: Text(shop.name, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
      subtitle: Text(shop.address.trim().isEmpty ? 'Address not listed' : shop.address,
          maxLines: 2, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
      trailing: const Icon(Icons.arrow_outward_rounded, size: 18, color: AppColors.secondary),
      onTap: () => submit(shop),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shops = matches;
    // Keep the sheet above the keyboard and let the content scroll on small phones.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Material(
              color: AppColors.background.withValues(alpha: 0.95),
              child: SizedBox(
                height: 480,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  children: [
                    Center(child: Container(
                      width: 36, height: 4,
                      decoration: BoxDecoration(color: AppColors.border,
                          borderRadius: BorderRadius.circular(8)),
                    )),
                    const SizedBox(height: 8),
                    Row(children: [
                      const Expanded(child: Text('Find a barber shop',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700,
                              color: AppColors.text))),
                      IconButton(tooltip: 'Close search',
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded)),
                    ]),
                    if (widget.isDemo)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: Text('Searching sample shops',
                            style: TextStyle(color: AppColors.secondary, fontSize: 12)),
                      ),
                    searchField(),
                    const SizedBox(height: 12),
                    // Search the whole supplied list, not only the current viewport.
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: const CircleAvatar(backgroundColor: AppColors.avatar,
                          child: Icon(Icons.map_outlined, color: AppColors.primary)),
                      title: Text(query.trim().isEmpty ? 'Show all shops on map' : 'Show matches on map',
                          style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
                      onTap: () => submit(),
                    ),
                    const Divider(color: AppColors.border),
                    Padding(padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(query.trim().isEmpty ? 'Available shops' : '${shops.length} matching shops',
                            style: const TextStyle(color: AppColors.secondary, fontSize: 12))),
                    if (shops.isEmpty)
                      const Padding(padding: EdgeInsets.symmetric(vertical: 14),
                          child: Text('No matching shops. Try a different name or area.',
                              style: TextStyle(color: AppColors.secondary))),
                    for (final shop in shops) shopRow(shop),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}