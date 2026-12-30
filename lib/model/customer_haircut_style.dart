// Used by Customer · Face Scan and My Styles.
// Describes one suggested haircut and its example image.
// US20, US21, US54: One hairstyle used in suggestions, saved styles and shop search.
class CustomerHaircutStyle {
  const CustomerHaircutStyle({
    required this.id,
    required this.name,
    required this.reason,
    required this.aliases,
  });

  final String id;
  final String name;
  final String reason;
  final List<String> aliases;

  // Each example image is included with the app, so it also works offline.
  String get imageAsset => 'assets/images/face_styles/$id.jpg';
}
