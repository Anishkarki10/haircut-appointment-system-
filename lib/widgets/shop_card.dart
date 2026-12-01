import '../widgets/shop_model.dart';
import 'package:flutter/material.dart';

// ONE shop card. Written once, reused for every shop.
class ShopCard extends StatelessWidget {
  ShopModel shop;
  VoidCallback onTap; // runs when the card is tapped
  VoidCallback onFavouriteTap; // runs when the heart is tapped

  ShopCard({
    super.key,
    required this.shop,
    required this.onTap,
    required this.onFavouriteTap,
  });

  // grey box shown when there is no image or it fails to load
  Widget imagePlaceholder() {
    return Container(
      height: 140,
      width: 125,
      color: Colors.grey.shade300,
      child: Icon(Icons.content_cut),
    );
  }

  // picks the right way to show the image
  Widget shopImage() {
    if (shop.imageUrl == "") {
      return imagePlaceholder();
    }
    if (shop.imageUrl.startsWith("http")) {
      // picture from the internet (Google / your backend)
      return Image.network(
        shop.imageUrl,
        height: 140,
        width: 125,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => imagePlaceholder(),
      );
    }
    // picture from your assets folder (for testing)
    return Image.asset(
      shop.imageUrl,
      height: 140,
      width: 125,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => imagePlaceholder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: 14),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            shopImage(),
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // name and heart
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            shop.name,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: onFavouriteTap,
                          child: Icon(
                            shop.isFavourite
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: shop.isFavourite ? Colors.red : Colors.black,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),

                    // rating and address
                    Row(
                      children: [
                        Icon(Icons.star, color: Colors.amber.shade700, size: 18),
                        SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            "${shop.rating} (${shop.reviewCount}) · ${shop.address}",
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),

                    // price, crowd chip, next slot
                    // (these come from your own backend, so they may be empty)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          shop.startingPrice != null
                              ? "From £${shop.startingPrice}"
                              : "Price not listed",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (shop.crowdLevel != null)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.teal.shade50,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              shop.crowdLevel ?? "",
                              style: TextStyle(fontSize: 12, color: Colors.teal),
                            ),
                          ),
                        Text(
                          shop.nextSlot ?? "No slots yet",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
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
