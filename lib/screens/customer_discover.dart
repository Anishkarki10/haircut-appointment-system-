import '../constants/app_images.dart';
import '../widgets/shop_model.dart';
import '../widgets/custom_appbar.dart';
import '../widgets/custom_bottom_navbar.dart';
import '../widgets/shop_card.dart';
import '../widgets/workplace_signin_sheet.dart';
import 'package:flutter/material.dart';

class CustomerDiscoverScreen extends StatefulWidget {
  const CustomerDiscoverScreen({super.key});

  @override
  State<CustomerDiscoverScreen> createState() => _CustomerDiscoverScreenState();
}

class _CustomerDiscoverScreenState extends State<CustomerDiscoverScreen> {
  int selectedIndex = 0; // which bottom tab is open
  String currentRole = "Customer"; // active workspace role

  // ---- data for the screen ----
  List<ShopModel> shops = [];
  bool isLoading = true; // true while waiting for the shops
  String errorMessage = ""; // filled if something goes wrong

  // ---- search ----
  TextEditingController searchController = TextEditingController();
  String searchText = "";

  // ---- user location ----
  // LATER: get these from the phone's GPS and turn them into an area name
  double userLatitude = 51.5392;
  double userLongitude = -0.1426;
  String areaName = "Camden";

  // runs once when the screen opens
  @override
  void initState() {
    super.initState();
    loadShops();
  }

  // Opens the sign-in bottom sheet when Barber or Admin is tapped
  void handleRoleSelected(String newRole) {
    if (newRole == "Customer") {
      setState(() {
        currentRole = "Customer";
      });
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return WorkspaceSignInSheet(
          initialRole: newRole,
          onSuccess: (signedInRole, idOrEmail, password) {
            setState(() {
              currentRole = signedInRole;
            });
            // LATER: call your Node.js login endpoint and navigate to
            // BarberDashboardScreen or AdminDashboardScreen once authenticated
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Signed in as $signedInRole")),
            );
          },
        );
      },
    );
  }

  // =========================================================================
  // THE BACKEND FUNCTION - this is the only place you need to change
  // when your Node.js server is ready.
  // "async / await" just means "wait here until the server answers".
  // =========================================================================
  Future<void> loadShops() async {
    setState(() {
      isLoading = true;
      errorMessage = "";
    });

    try {
      // ---------- LATER: replace everything in this block with this ----------
      // final response = await http.get(Uri.parse(
      //   "http://10.0.2.2:3000/shops?lat=$userLatitude&lng=$userLongitude&search=$searchText",
      // ));
      // List data = jsonDecode(response.body);
      // List<ShopModel> result = [];
      // for (int i = 0; i < data.length; i++) {
      //   result.add(ShopModel.fromJson(data[i]));
      // }
      // shops = result;
      // -----------------------------------------------------------------------

      // ---------- FAKE DATA (delete when the backend is ready) ----------
      await Future.delayed(const Duration(seconds: 1)); // pretend to wait for server

      List<ShopModel> fakeShops = [
        ShopModel(
          placeId: "1",
          name: "North & Co.",
          address: "Camden High Street",
          latitude: 51.5392,
          longitude: -0.1426,
          imageUrl: AppImages.placeholder,
          rating: 4.9,
          reviewCount: 128,
          startingPrice: 18,
          crowdLevel: "Quiet",
          nextSlot: "10:30 next",
        ),
        ShopModel(
          placeId: "2",
          name: "The Good Chair",
          address: "Kentish Town",
          latitude: 51.5502,
          longitude: -0.1405,
          imageUrl: AppImages.placeholder,
          rating: 4.8,
          reviewCount: 94,
          startingPrice: 16,
          crowdLevel: "Quiet",
          nextSlot: "11:15 next",
        ),
        ShopModel(
          placeId: "3",
          name: "Rook Barbering",
          address: "Mornington Crescent",
          latitude: 51.5342,
          longitude: -0.1387,
          imageUrl: AppImages.placeholder,
          rating: 4.7,
          reviewCount: 76,
        ),
      ];

      // the backend will do the searching later, so this part is fake too
      shops = [];
      for (int i = 0; i < fakeShops.length; i++) {
        String name = fakeShops[i].name.toLowerCase();
        if (name.contains(searchText.toLowerCase())) {
          shops.add(fakeShops[i]);
        }
      }
      // -----------------------------------------------------------------
    } catch (e) {
      errorMessage = "Could not load shops. Please try again.";
    }

    setState(() {
      isLoading = false;
    });
  }

  // heart button
  void toggleFavourite(ShopModel shop) {
    setState(() {
      shop.isFavourite = !shop.isFavourite;
    });
    // LATER: send shop.placeId to your backend to save the favourite
  }

  // tapping a shop card
  void openShop(ShopModel shop) {
    // LATER: Navigator.push(... ShopDetailScreen(shop: shop) ...)
  }

  @override
  Widget build(BuildContext context) {
    // one page per bottom tab (replace the Center widgets with your pages later)
    List<Widget> pages = [
      discoverPage(),
      const Center(child: Text("Map")),
      const Center(child: Text("Bookings")),
      const Center(child: Text("Profile")),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: CustomBottomNav(
        currentIndex: selectedIndex,
        onTap: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
      ),
      body: SafeArea(
        child: Column(
          children: [
            CustomAppBar(
              role: currentRole,
              onRoleChanged: handleRoleSelected,
            ),
            Expanded(child: pages[selectedIndex]),
          ],
        ),
      ),
    );
  }

  // ---------------- Discover tab ----------------
  Widget discoverPage() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // location, title and bell
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "NEAR ${areaName.toUpperCase()}",
                      style: const TextStyle(
                        color: Colors.teal,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      "Find your next cut.",
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Stack(
                  children: [
                    Container(
                      height: 52,
                      width: 52,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: const Icon(Icons.notifications_none),
                    ),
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
                ),
              ],
            ),
            const SizedBox(height: 16),

            // search bar and filter icon
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: searchController,
                    textInputAction: TextInputAction.search,
                    // runs when the user presses the search key on the keyboard
                    onSubmitted: (value) {
                      searchText = value;
                      loadShops();
                    },
                    decoration: InputDecoration(
                      hintText: "Shop or area",
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.grey.shade200,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          width: 1,
                          color: Colors.transparent,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(width: 1, color: Colors.teal),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  height: 52,
                  width: 52,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: const Icon(Icons.tune),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // face scan box
            Container(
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
                          "Not sure what suits you?",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          "Try a private face scan",
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // "Nearby shops" and Map link
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Nearby shops",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedIndex = 1; // go to the Map tab
                    });
                  },
                  child: const Row(
                    children: [
                      Icon(Icons.map_outlined, size: 18, color: Colors.teal),
                      SizedBox(width: 4),
                      Text(
                        "Map",
                        style: TextStyle(
                          color: Colors.teal,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            shopList(),
          ],
        ),
      ),
    );
  }

  // Shows a spinner, an error, "no shops", or the list of cards
  Widget shopList() {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.only(top: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (errorMessage != "") {
      return Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Center(child: Text(errorMessage)),
      );
    }

    if (shops.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 40),
        child: Center(child: Text("No shops found")),
      );
    }

    // this "for" makes one ShopCard for every shop in the list
    return Column(
      children: [
        for (int i = 0; i < shops.length; i++)
          ShopCard(
            shop: shops[i],
            onTap: () {
              openShop(shops[i]);
            },
            onFavouriteTap: () {
              toggleFavourite(shops[i]);
            },
          ),
      ],
    );
  }
}