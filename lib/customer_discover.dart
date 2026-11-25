
import 'package:flutter/material.dart';

// Salon data model
// Later, this model can receive data from your Node.js API.

class Salon {
  final String id;
  final String name;
  final double rating;
  final int reviews;
  final String location;
  final int startingPrice;
  final String nextAvailable;
  final String imagePath;

  const Salon({
    required this.id,
    required this.name,
    required this.rating,
    required this.reviews,
    required this.location,
    required this.startingPrice,
    required this.nextAvailable,
    required this.imagePath,
  });

  // Converts JSON received from the backend into a Salon object.
  factory Salon.fromJson(Map<String, dynamic> json) {
    return Salon(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      rating: double.tryParse(json['rating']?.toString() ?? '') ?? 0,
      reviews: int.tryParse(json['reviews']?.toString() ?? '') ?? 0,
      location: json['location']?.toString() ?? '',
      startingPrice:
      int.tryParse(json['startingPrice']?.toString() ?? '') ?? 0,
      nextAvailable:
      json['nextAvailable']?.toString() ?? 'Check availability',
      imagePath: json['imageUrl']?.toString() ?? '',
    );
  }
}

// Main customer dashboard

class CustomerDiscoverScreen extends StatefulWidget {
  const CustomerDiscoverScreen({super.key});

  @override
  State<CustomerDiscoverScreen> createState() =>
      _CustomerDiscoverScreenState();
}

class _CustomerDiscoverScreenState extends State<CustomerDiscoverScreen> {
  int selectedIndex = 0;

  String selectedRole = "Customer";

  final PageController pageController = PageController();

  final TextEditingController searchController = TextEditingController();

  Set<String> favourites = {};

  // Sample salon data.
  // Later, replace this list with data received from your backend.

  List<Salon> salons = [
    Salon(
      id: '1',
      name: 'North & Co.',
      rating: 4.9,
      reviews: 128,
      location: 'Camden High Street',
      startingPrice: 18,
      nextAvailable: '10:30 next',
      imagePath: 'assets/images/placeholder_temp.png',
    ),

    Salon(
      id: '2',
      name: 'The Good Chair',
      rating: 4.8,
      reviews: 94,
      location: 'Kentish Town',
      startingPrice: 16,
      nextAvailable: '11:15 next',
      imagePath: 'assets/images/placeholder_temp.png',
    ),

    Salon(
      id: '3',
      name: 'Rook Barbering',
      rating: 4.7,
      reviews: 76,
      location: 'Mornington Crescent',
      startingPrice: 20,
      nextAvailable: '12:00 next',
      imagePath: 'assets/images/placeholder_temp.png',
    ),
  ];

  // Search salons by name or location.

  List<Salon> get filteredSalons {
    String search = searchController.text.toLowerCase();

    return salons.where((salon) {
      return salon.name.toLowerCase().contains(search) ||
          salon.location.toLowerCase().contains(search);
    }).toList();
  }

  // App colours

  final Color green = const Color(0xFF22684F);
  final Color dark = const Color(0xFF17221E);
  final Color background = const Color(0xFFFCFDFC);
  final Color grey = const Color(0xFF818B86);
  final Color border = const Color(0xFFE6EAE7);

  @override
  void dispose() {
    pageController.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      // Bottom navigation

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: border),
          ),
        ),
        child: SafeArea(
          top: false,
          child: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: selectedIndex,

            onTap: (index) {
              setState(() {
                selectedIndex = index;
              });

              pageController.jumpToPage(index);
            },

            selectedItemColor: green,
            unselectedItemColor: grey,
            backgroundColor: Colors.white,
            showSelectedLabels: true,
            showUnselectedLabels: true,

            selectedLabelStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),

            unselectedLabelStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),

            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.explore_outlined),
                label: 'Discover',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.map_outlined),
                label: 'Map',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.calendar_month_outlined),
                label: 'Bookings',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),

      // Main screen

      body: SafeArea(
        bottom: false,
        child: Column(
          children: [

            // Header

            _buildHeader(),

            Divider(
              height: 1,
              color: border,
            ),

            // Page navigation

            Expanded(
              child: PageView(
                controller: pageController,

                onPageChanged: (index) {
                  setState(() {
                    selectedIndex = index;
                  });
                },

                children: [
                  _buildDiscoverPage(),
                  _buildSimplePage('Map', Icons.map_outlined),
                  _buildSimplePage(
                    'Bookings',
                    Icons.calendar_month_outlined,
                  ),
                  _buildSimplePage('Profile', Icons.person_outline),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Header with logo and role selection

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 10,
      ),

      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [

          Text(
            'KapalTime',
            style: TextStyle(
              color: green,
              fontWeight: FontWeight.bold,
              fontSize: 15,
              letterSpacing: 2,
            ),
          ),

          Container(
            padding: const EdgeInsets.all(4),

            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: border),
              borderRadius: BorderRadius.circular(16),
            ),

            child: Row(
              children: [
                _roleButton('Customer'),
                _roleButton('Barber'),
                _roleButton('Admin'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Role selection buttons

  Widget _roleButton(String role) {
    bool isSelected = selectedRole == role;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedRole = role;
        });
      },

      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),

        decoration: BoxDecoration(
          color: isSelected ? dark : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),

        child: Text(
          role,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : grey,
          ),
        ),
      ),
    );
  }

  // Customer discover page

  Widget _buildDiscoverPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
        vertical: 25,
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // Location and heading

          Row(
            children: [

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Text(
                      'NEAR CAMDEN',
                      style: TextStyle(
                        color: green,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Find your next cut.',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -1,
                        color: Color(0xFF111A17),
                      ),
                    ),
                  ],
                ),
              ),

              // Notification button

              Container(
                width: 50,
                height: 50,

                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: border),
                ),

                child: Stack(
                  children: [

                    Center(
                      child: Icon(
                        Icons.notifications_none,
                        size: 27,
                        color: dark,
                      ),
                    ),

                    Positioned(
                      right: 11,
                      top: 10,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Colors.deepOrange,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 25),

          // Search bar and filter

          Row(
            children: [

              Expanded(
                child: Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 18),

                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F3F1),
                    borderRadius: BorderRadius.circular(19),
                  ),

                  child: Row(
                    children: [

                      Icon(
                        Icons.search,
                        color: grey,
                        size: 24,
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: TextField(
                          controller: searchController,

                          onChanged: (value) {
                            setState(() {});
                          },

                          decoration: InputDecoration(
                            hintText: 'Shop or area',
                            hintStyle: TextStyle(color: grey),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 10),

              Container(
                width: 54,
                height: 54,

                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: border),
                ),

                child: Icon(
                  Icons.tune,
                  color: dark,
                  size: 25,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Face scanning section

          GestureDetector(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Face scan feature coming soon.'),
                ),
              );
            },

            child: Container(
              padding: const EdgeInsets.all(16),

              decoration: BoxDecoration(
                color: const Color(0xFFF3EFE4),
                borderRadius: BorderRadius.circular(20),
              ),

              child: Row(
                children: [

                  Container(
                    width: 52,
                    height: 52,

                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                    ),

                    child: const Icon(
                      Icons.face_retouching_natural,
                      color: Color(0xFF77551F),
                      size: 27,
                    ),
                  ),

                  const SizedBox(width: 14),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [

                        Text(
                          'Not sure what suits you?',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),

                        SizedBox(height: 5),

                        Text(
                          'Try a private face scan',
                          style: TextStyle(
                            color: Colors.blueGrey,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Icon(
                    Icons.chevron_right,
                    size: 27,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Nearby shops heading

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [

              const Text(
                'Nearby shops',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),

              GestureDetector(
                onTap: () {
                  setState(() {
                    selectedIndex = 1;
                  });

                  pageController.jumpToPage(1);
                },

                child: Row(
                  children: [

                    Icon(
                      Icons.map_outlined,
                      color: green,
                      size: 21,
                    ),

                    const SizedBox(width: 7),

                    Text(
                      'Map',
                      style: TextStyle(
                        color: green,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Salon list

          if (filteredSalons.isEmpty)
            const Padding(
              padding: EdgeInsets.all(25),
              child: Center(
                child: Text('No salons found.'),
              ),
            ),

          for (Salon salon in filteredSalons)
            Padding(
              padding: const EdgeInsets.only(bottom: 13),

              child: SalonCard(
                salon: salon,

                isFavorite: favourites.contains(salon.id),

                onFavoriteTap: () {
                  setState(() {
                    if (favourites.contains(salon.id)) {
                      favourites.remove(salon.id);
                    } else {
                      favourites.add(salon.id);
                    }
                  });
                },
              ),
            ),
        ],
      ),
    );
  }

  // Placeholder pages for bottom navigation

  Widget _buildSimplePage(String title, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [

          Icon(
            icon,
            size: 55,
            color: green,
          ),

          const SizedBox(height: 15),

          Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// Individual salon card
// Keeping this separate makes it easier to reuse.

class SalonCard extends StatelessWidget {
  final Salon salon;
  final bool isFavorite;
  final VoidCallback onFavoriteTap;

  const SalonCard({
    super.key,
    required this.salon,
    required this.isFavorite,
    required this.onFavoriteTap,
  });

  // Salon image with a fallback if the image is missing.

  Widget _buildImage() {
    Widget fallback = Container(
      color: const Color(0xFFE9E7DF),
      child: const Center(
        child: Icon(
          Icons.storefront,
          size: 40,
          color: Colors.grey,
        ),
      ),
    );

    if (salon.imagePath.startsWith('http')) {
      return Image.network(
        salon.imagePath,
        width: 135,
        height: 212,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }

    return Image.asset(
      salon.imagePath,
      width: 135,
      height: 212,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 212,

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE5EAE7),
        ),
      ),

      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),

        child: Row(
          children: [

            // Salon image

            _buildImage(),

            // Salon information

            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // Name and favourite icon

                    Row(
                      children: [

                        Expanded(
                          child: Text(
                            salon.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,

                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        GestureDetector(
                          onTap: onFavoriteTap,

                          child: Icon(
                            isFavorite
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: isFavorite
                                ? Colors.red
                                : const Color(0xFF17221E),
                            size: 25,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // Rating and location

                    Row(
                      children: [

                        const Icon(
                          Icons.star,
                          color: Color(0xFFD99A36),
                          size: 18,
                        ),

                        const SizedBox(width: 4),

                        Expanded(
                          child: Text(
                            '${salon.rating} (${salon.reviews}) · ${salon.location}',

                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,

                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.blueGrey,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const Spacer(),

                    // Price, atmosphere and availability

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [

                        Text(
                          'From £${salon.startingPrice}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),

                          decoration: BoxDecoration(
                            color: const Color(0xFFDDEDE5),
                            borderRadius: BorderRadius.circular(15),
                          ),

                          child: const Text(
                            'Quiet',
                            style: TextStyle(
                              color: Color(0xFF22684F),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Align(
                      alignment: Alignment.centerRight,

                      child: Text(
                        salon.nextAvailable,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.blueGrey,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
