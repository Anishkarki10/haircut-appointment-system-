import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'widgets/app_message.dart';
import 'constants/service_catalog.dart';
import 'screens/customer_booking_screen.dart';
import 'widgets/shop_photo.dart';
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

  ShopModel get shop => widget.shop;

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

  // Use the same uploaded shop photo as Discover and the map preview.
  Widget imageCarousel() {
    return SizedBox(
      height: 250,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ShopPhoto(shop: shop),
          Positioned(top: 15, left: 15, child: circleButton(
            icon: LucideIcons.arrowLeft,
            onTap: () => Navigator.maybePop(context),
          )),
          Positioned(top: 15, right: 15, child: circleButton(
            icon: isFavourite ? Icons.favorite : LucideIcons.heart,
            color: isFavourite ? Colors.red : textColor,
            onTap: toggleFavourite,
          )),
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
                shop.address,
                style: TextStyle(
                  fontSize: 13,
                  color: secondaryColor,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        if (shop.reviewCount > 0)
          Row(children: [
            starRating(color: const Color(0xFFD28B20), rating: shop.rating),
            const SizedBox(width: 8),
            Text('${shop.rating.toStringAsFixed(1)} (${shop.reviewCount} reviews)'),
          ])
        else
          Text('No reviews yet', style: TextStyle(color: secondaryColor)),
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

  // List only the services this barber actually published.
  Widget servicesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Services'),
        const SizedBox(height: 6),
        Text(shop.priceLabel, style: TextStyle(color: primaryColor)),
        const SizedBox(height: 12),
        if (shop.offeredServices.isEmpty)
          Text('This shop has not published any services yet.',
              style: TextStyle(color: secondaryColor)),
        for (final service in shop.offeredServices) ...[
          serviceTile(name: service.name, duration: '${service.minutes} min',
              price: formatRupees(service.price)),
          Divider(color: borderColor, height: 1),
        ],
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

  Widget openingHoursSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      sectionTitle('Opening hours'),
      const SizedBox(height: 8),
      Text('Opening hours are not listed yet.', style: TextStyle(color: secondaryColor)),
    ],
  );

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

  // Real review information can be connected in a later sprint.
  Widget reviewCard() => Text(
    shop.reviewCount == 0 ? 'No reviews yet' : '${shop.reviewCount} reviews',
    style: TextStyle(color: secondaryColor),
  );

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
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => CustomerBookingScreen(shop: shop),
                ));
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