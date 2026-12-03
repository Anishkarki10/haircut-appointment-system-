import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'widgets/app_message.dart';
import 'widgets/shop_model.dart';

class BarberDetailsScreen extends StatefulWidget {
  const BarberDetailsScreen({
    super.key,
    required this.shop,
    this.onFavouriteTap,
  });

  // The shop the customer selected on the discover screen
  final ShopModel shop;

  // Lets the previous screen keep its favourite state in sync
  final VoidCallback? onFavouriteTap;

  @override
  State<BarberDetailsScreen> createState() =>
      _BarberDetailsScreenState();
}

class _BarberDetailsScreenState extends State<BarberDetailsScreen> {
  final Color primaryColor = const Color(0xFF205E48);
  final Color backgroundColor = const Color(0xFFF8FAF9);
  final Color textColor = const Color(0xFF17211C);
  final Color secondaryColor = const Color(0xFF68736D);
  final Color borderColor = const Color(0xFFDFE5E1);
  final Color lightGreen = const Color(0xFFD8EBE2);

  bool isFavourite = false;

  int currentImage = 0;

  final List<String> galleryImages = [
    'assets/image/barbershop_1.jpg',
    'assets/image/barbershop_2.jpg',
    'assets/image/barbershop_3.jpg',
    'assets/image/barbershop_4.jpg',
  ];

  ShopModel get shop => widget.shop;

  // Shop's own photo first (if it has a real one), then the gallery
  List<String> get shopImages {
    final images = <String>[];

    if (shop.imageUrl.isNotEmpty &&
        !shop.imageUrl.contains('placeholder')) {
      images.add(shop.imageUrl);
    }

    images.addAll(galleryImages);
    return images;
  }

  @override
  void initState() {
    super.initState();
    isFavourite = shop.isFavourite;
  }

  void toggleFavourite() {
    setState(() {
      isFavourite = !isFavourite;
    });

    if (widget.onFavouriteTap != null) {
      widget.onFavouriteTap!();
    } else {
      shop.isFavourite = isFavourite;
    }
  }

  // Shows a network image or an asset depending on the path
  Widget shopImage(String path, Widget fallback) {
    if (path.startsWith('http')) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }

    return Image.asset(
      path,
      fit: BoxFit.cover,
      width: double.infinity,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        backgroundColor: backgroundColor,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        toolbarHeight: 65,

        title: Text(
          'KapalTime',
          style: TextStyle(
            color: primaryColor,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 2.5,
          ),
        ),
      ),

      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            imageCarousel(),

            Padding(
              padding: const EdgeInsets.all(20),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  shopInformation(),

                  const SizedBox(height: 20),

                  Divider(color: borderColor),

                  const SizedBox(height: 20),

                  servicesSection(),

                  const SizedBox(height: 25),

                  barbersSection(),

                  const SizedBox(height: 25),

                  openingHoursSection(),

                  const SizedBox(height: 25),

                  locationSection(),

                  const SizedBox(height: 25),

                  reviewCard(),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),

      bottomNavigationBar: bookingBar(),
    );
  }

  // Image carousel

  Widget imageCarousel() {
    return SizedBox(
      height: 280,
      width: double.infinity,

      child: Stack(
        children: [
          PageView.builder(
            itemCount: shopImages.length,

            onPageChanged: (index) {
              setState(() {
                currentImage = index;
              });
            },

            itemBuilder: (context, index) {
              return shopImage(
                shopImages[index],

                Container(
                    color: const Color(0xFFD8DFDA),

                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          LucideIcons.image,
                          size: 55,
                          color: secondaryColor,
                        ),

                        const SizedBox(height: 10),

                        Text(
                          '${shop.name} · Image ${index + 1}',
                          style: TextStyle(
                            color: secondaryColor,
                          ),
                        ),
                      ],
                    ),
                ),
              );
            },
          ),

          // Back button

          Positioned(
            top: 15,
            left: 15,

            child: circleButton(
              icon: LucideIcons.arrowLeft,

              onTap: () {
                Navigator.maybePop(context);
              },
            ),
          ),

          // Favourite button

          Positioned(
            top: 15,
            right: 15,

            child: circleButton(
              icon: isFavourite
                  ? Icons.favorite
                  : LucideIcons.heart,

              color: isFavourite ? Colors.red : textColor,

              onTap: toggleFavourite,
            ),
          ),

          // Image counter

          Positioned(
            bottom: 15,
            right: 15,

            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),

              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),

              child: Text(
                '${currentImage + 1}/${shopImages.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Reusable circular icon button

  Widget circleButton({
    required IconData icon,
    required VoidCallback onTap,
    Color? color,
  }) {
    return Material(
      color: backgroundColor,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 42,
          width: 42,
          child: Icon(
            icon,
            color: color ?? textColor,
            size: 21,
          ),
        ),
      ),
    );
  }

  // Shop information

  Widget shopInformation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          shop.name,
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.bold,
            color: textColor,
            letterSpacing: -1,
          ),
        ),

        const SizedBox(height: 8),

        Row(
          children: [
            Icon(
              LucideIcons.mapPin,
              size: 14,
              color: secondaryColor,
            ),

            const SizedBox(width: 5),

            Expanded(
              child: Text(
                '${shop.address} · Open until 19:00',
                style: TextStyle(
                  fontSize: 13,
                  color: secondaryColor,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        Row(
          children: [
            Text(
              shop.rating.toStringAsFixed(1),
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),

            const SizedBox(width: 10),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                starRating(
                  color: const Color(0xFFD28B20),
                  size: 14,
                  rating: shop.rating,
                ),

                const SizedBox(height: 3),

                Text(
                  '${shop.reviewCount} reviews',
                  style: TextStyle(
                    fontSize: 9,
                    color: secondaryColor,
                  ),
                ),
              ],
            ),

            const Spacer(),

            if (shop.crowdLevel != null)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 5,
              ),

              decoration: BoxDecoration(
                color: lightGreen,
                borderRadius: BorderRadius.circular(20),
              ),

              child: Text(
                '${shop.crowdLevel} now',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Star rating

  Widget starRating({
    required Color color,
    double size = 16,
    double rating = 5,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,

      children: List.generate(
        5,
            (index) {
          IconData icon = Icons.star;

          if (rating < index + 0.25) {
            icon = Icons.star_border;
          } else if (rating < index + 0.75) {
            icon = Icons.star_half;
          }

          return Icon(
            icon,
            color: color,
            size: size,
          );
        },
      ),
    );
  }

  // Services section

  Widget servicesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            sectionTitle('Services'),

            Text(
              'From £${shop.startingPrice ?? 14}',
              style: TextStyle(
                fontSize: 12,
                color: secondaryColor,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        serviceTile(
          name: 'Classic cut',
          duration: '30 min',
          price: '£22',
        ),

        Divider(color: borderColor, height: 1),

        serviceTile(
          name: 'Skin fade',
          duration: '45 min',
          price: '£26',
        ),

        Divider(color: borderColor, height: 1),

        serviceTile(
          name: 'Beard trim',
          duration: '20 min',
          price: '£14',
        ),

        Divider(color: borderColor, height: 1),
      ],
    );
  }

  // Reusable service item

  Widget serviceTile({
    required String name,
    required String duration,
    required String price,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),

      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                duration,
                style: TextStyle(
                  fontSize: 11,
                  color: secondaryColor,
                ),
              ),
            ],
          ),

          Text(
            price,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  // Barbers section

  Widget barbersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Barbers'),

        const SizedBox(height: 15),

        Row(
          children: [
            Expanded(
              child: barberCard(
                initials: 'RM',
                name: 'Ram',
                speciality: 'Fades & textured cuts',
              ),
            ),

            const SizedBox(width: 15),

            Expanded(
              child: barberCard(
                initials: 'RJ',
                name: 'Raju',
                speciality: 'Classic barbering',
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Reusable barber card

  Widget barberCard({
    required String initials,
    required String name,
    required String speciality,
    String? imagePath,
  }) {
    return Row(
      children: [
        CircleAvatar(
          radius: 21,
          backgroundColor: lightGreen,

          foregroundImage: imagePath != null
              ? AssetImage(imagePath)
              : null,

          child: Text(
            initials,
            style: TextStyle(
              color: primaryColor,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                speciality,
                style: TextStyle(
                  fontSize: 9,
                  color: secondaryColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Opening hours section

  final List<List<String>> openingHours = const [
    ['Monday', '09:00 – 19:00'],
    ['Tuesday', '09:00 – 19:00'],
    ['Wednesday', '09:00 – 19:00'],
    ['Thursday', '09:00 – 20:00'],
    ['Friday', '09:00 – 20:00'],
    ['Saturday', '08:30 – 18:00'],
    ['Sunday', 'Closed'],
  ];

  Widget openingHoursSection() {
    final today = DateTime.now().weekday - 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Opening hours'),

        const SizedBox(height: 12),

        for (int i = 0; i < openingHours.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),

            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  openingHours[i][0],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                    i == today ? FontWeight.bold : FontWeight.normal,
                    color: i == today ? primaryColor : textColor,
                  ),
                ),

                Text(
                  openingHours[i][1],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                    i == today ? FontWeight.bold : FontWeight.normal,
                    color: i == today ? primaryColor : secondaryColor,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // Location section

  Widget locationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Location'),

        const SizedBox(height: 12),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),

          decoration: BoxDecoration(
            border: Border.all(color: borderColor),
            borderRadius: BorderRadius.circular(18),
          ),

          child: Row(
            children: [
              Container(
                height: 44,
                width: 44,

                decoration: BoxDecoration(
                  color: lightGreen,
                  borderRadius: BorderRadius.circular(12),
                ),

                child: Icon(
                  LucideIcons.mapPin,
                  color: primaryColor,
                  size: 20,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shop.address,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      '${shop.latitude.toStringAsFixed(4)}, '
                          '${shop.longitude.toStringAsFixed(4)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: secondaryColor,
                      ),
                    ),
                  ],
                ),
              ),

              TextButton(
                onPressed: () {
                  AppMessage.show(
                    context,
                    title: shop.name,
                    message: 'Directions are coming soon',
                  );
                },

                child: Text(
                  'Directions',
                  style: TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Customer review card

  Widget reviewCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: const Color(0xFFEEF2EF),
        borderRadius: BorderRadius.circular(18),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '"Exactly what I asked for."',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),

              starRating(
                color: textColor,
                size: 18,
              ),
            ],
          ),

          const SizedBox(height: 15),

          Text(
            'Quick, friendly and a great cut. — Noah, 2 days ago',
            style: TextStyle(
              fontSize: 10,
              color: secondaryColor,
            ),
          ),
        ],
      ),
    );
  }

  // Reusable section title

  Widget sectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: textColor,
      ),
    );
  }

  // Next free slot text for the booking bar

  String nextAvailable() {
    final slot = shop.nextSlot;

    if (slot == null || slot.isEmpty) {
      return 'Check availability';
    }

    return 'Today, ${slot.replaceAll(' next', '')}';
  }

  // Fixed bottom booking bar

  Widget bookingBar() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 12,
      ),

      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          top: BorderSide(
            color: borderColor,
          ),
        ),
      ),

      child: SafeArea(
        top: false,

        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Next available',
                  style: TextStyle(
                    fontSize: 10,
                    color: secondaryColor,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  nextAvailable(),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ],
            ),

            ElevatedButton(
              onPressed: () {
                // Add booking screen navigation here.
              },

              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                elevation: 2,

                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),

              child: const Text(
                'Book now',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}