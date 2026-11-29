import 'package:flutter/material.dart';

import '../constants/app_images.dart';
import '../widgets/custom_appbar.dart';
import '../widgets/custom_bottom_navbar.dart';
import '../widgets/shop_card.dart';
import '../widgets/shop_model.dart';
import '../widgets/workplace_signin_sheet.dart';

const _accent = Colors.teal;

class CustomerDiscoverScreen extends StatefulWidget {
  const CustomerDiscoverScreen({super.key});

  @override
  State<CustomerDiscoverScreen> createState() => _CustomerDiscoverScreenState();
}

class _CustomerDiscoverScreenState extends State<CustomerDiscoverScreen> {
  final searchController = TextEditingController();

  int selectedIndex = 0; // which bottom tab is open
  String currentRole = 'Customer';

  List<ShopModel> shops = [];
  bool isLoading = true;
  String? errorMessage;

  // LATER: get these from the phone's GPS and turn them into an area name
  double userLatitude = 51.5392;
  double userLongitude = -0.1426;
  String areaName = 'Camden';

  @override
  void initState() {
    super.initState();
    loadShops();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ---------------- Actions ----------------

  // Customer switches directly; Barber / Admin open the sign-in sheet first.
  void handleRoleSelected(String newRole) {
    if (newRole == 'Customer') {
      setState(() => currentRole = newRole);
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WorkspaceSignInSheet(
        initialRole: newRole,
        onSuccess: (signedInRole, idOrEmail, password) {
          setState(() => currentRole = signedInRole);
          // LATER: call your Node.js login endpoint, then navigate to
          // BarberDashboardScreen or AdminDashboardScreen
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Signed in as $signedInRole')),
          );
        },
      ),
    );
  }

  // THE BACKEND FUNCTION - the only place to change when the server is ready.
  Future<void> loadShops() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      // LATER: replace the fake block below with:
      // final response = await http.get(Uri.parse(
      //   'http://10.0.2.2:3000/shops'
      //   '?lat=$userLatitude&lng=$userLongitude&search=${searchController.text}',
      // ));
      // final List data = jsonDecode(response.body);
      // shops = data.map((json) => ShopModel.fromJson(json)).toList();

      // ---------- FAKE DATA (delete when the backend is ready) ----------
      await Future.delayed(const Duration(seconds: 1));
      final query = searchController.text.toLowerCase();
      shops = _fakeShops
          .where((shop) => shop.name.toLowerCase().contains(query))
          .toList();
      // ------------------------------------------------------------------
    } catch (e) {
      errorMessage = 'Could not load shops. Please try again.';
    }

    if (!mounted) return; // screen was closed while waiting
    setState(() => isLoading = false);
  }

  void toggleFavourite(ShopModel shop) {
    setState(() => shop.isFavourite = !shop.isFavourite);
    // LATER: send shop.placeId to your backend to save the favourite
  }

  void openShop(ShopModel shop) {
    // LATER: Navigator.push(... ShopDetailScreen(shop: shop) ...)
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    final pages = [
      discoverPage(),
      const Center(child: Text('Map')),
      const Center(child: Text('Bookings')),
      const Center(child: Text('Profile')),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: CustomBottomNav(
        currentIndex: selectedIndex,
        onTap: (index) => setState(() => selectedIndex = index),
      ),
      body: SafeArea(
        child: Column(
          children: [
            CustomAppBar(role: currentRole, onRoleChanged: handleRoleSelected),
            Expanded(child: pages[selectedIndex]),
          ],
        ),
      ),
    );
  }

  Widget discoverPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(areaName: areaName),
          const SizedBox(height: 16),
          _SearchRow(
            controller: searchController,
            onSubmitted: loadShops,
          ),
          const SizedBox(height: 16),
          const _FaceScanBanner(),
          const SizedBox(height: 24),
          _SectionHeader(
            title: 'Nearby shops',
            onMapTap: () => setState(() => selectedIndex = 1),
          ),
          const SizedBox(height: 12),
          shopList(),
        ],
      ),
    );
  }

  // Shows a spinner, an error, "no shops", or the list of cards
  Widget shopList() {
    final error = errorMessage;

    if (isLoading) return _centered(const CircularProgressIndicator());
    if (error != null) return _centered(Text(error));
    if (shops.isEmpty) return _centered(const Text('No shops found'));

    return Column(
      children: [
        for (final shop in shops)
          ShopCard(
            shop: shop,
            onTap: () => openShop(shop),
            onFavouriteTap: () => toggleFavourite(shop),
          ),
      ],
    );
  }

  Widget _centered(Widget child) {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Center(child: child),
    );
  }
}

// =========================================================================
// Small widgets used only by this screen
// =========================================================================

class _Header extends StatelessWidget {
  const _Header({required this.areaName});

  final String areaName;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'NEAR ${areaName.toUpperCase()}',
              style: const TextStyle(
                color: _accent,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Find your next cut.',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const _CircleIcon(Icons.notifications_none, showBadge: true),
      ],
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow({required this.controller, required this.onSubmitted});

  final TextEditingController controller;
  final VoidCallback onSubmitted;

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(width: 1, color: color),
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => onSubmitted(),
            decoration: InputDecoration(
              hintText: 'Shop or area',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.grey.shade200,
              enabledBorder: _border(Colors.transparent),
              focusedBorder: _border(_accent),
            ),
          ),
        ),
        const SizedBox(width: 10),
        const _CircleIcon(Icons.tune),
      ],
    );
  }
}

class _FaceScanBanner extends StatelessWidget {
  const _FaceScanBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.brown.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.face_retouching_natural),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Not sure what suits you?',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Try a private face scan',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onMapTap});

  final String title;
  final VoidCallback onMapTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        GestureDetector(
          onTap: onMapTap,
          child: const Row(
            children: [
              Icon(Icons.map_outlined, size: 18, color: _accent),
              SizedBox(width: 4),
              Text(
                'Map',
                style: TextStyle(color: _accent, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// The round outlined button used for the bell and the filter icon
class _CircleIcon extends StatelessWidget {
  const _CircleIcon(this.icon, {this.showBadge = false});

  final IconData icon;
  final bool showBadge; // little red dot, e.g. unread notifications

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          height: 52,
          width: 52,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Icon(icon),
        ),
        if (showBadge)
          Positioned(
            top: 12,
            right: 13,
            child: Container(
              height: 8,
              width: 8,
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }
}

// ---------- FAKE DATA (delete when the backend is ready) ----------
final _fakeShops = [
  ShopModel(
    placeId: '1',
    name: 'North & Co.',
    address: 'Camden High Street',
    latitude: 51.5392,
    longitude: -0.1426,
    imageUrl: AppImages.placeholder,
    rating: 4.9,
    reviewCount: 128,
    startingPrice: 18,
    crowdLevel: 'Quiet',
    nextSlot: '10:30 next',
  ),
  ShopModel(
    placeId: '2',
    name: 'The Good Chair',
    address: 'Kentish Town',
    latitude: 51.5502,
    longitude: -0.1405,
    imageUrl: AppImages.placeholder,
    rating: 4.8,
    reviewCount: 94,
    startingPrice: 16,
    crowdLevel: 'Quiet',
    nextSlot: '11:15 next',
  ),
  ShopModel(
    placeId: '3',
    name: 'Rook Barbering',
    address: 'Mornington Crescent',
    latitude: 51.5342,
    longitude: -0.1387,
    imageUrl: AppImages.placeholder,
    rating: 4.7,
    reviewCount: 76,
  ),
];