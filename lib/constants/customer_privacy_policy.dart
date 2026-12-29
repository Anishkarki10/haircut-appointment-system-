// Used by Customer · Privacy Policy.
// Holds the sections shown when a customer reads the policy.
// Keep the customer privacy notice in one place for easy updates.
// The text shown on the Privacy Policy screen, including offline.
class CustomerPrivacyPolicy {
  static const title = 'Privacy Policy';

  // Introductory text shown before the policy sections.
  static const introduction =
      'This policy explains how KapalTime uses your information '
      'when you browse barber shops, manage your profile and book appointments.';

  // Each section supplies its heading and body to the Privacy Policy page.
  static const sections = <Map<String, String>>[
    {
      'title': 'Information we collect',
      'body': 'We use your name, email address, phone number, address, '
          'account ID and optional profile photo to manage your account. '
          'We also store appointment details, selected services, booking notes, '
          'ratings and reviews when you use those features.',
    },
    {
      'title': 'How we use your information',
      'body': 'Your information helps us manage your account, confirm and '
          'manage appointments, show relevant shops and provide reminders. '
          'Your selected salon can access booking details, including your '
          'name, phone number and booking notes, to manage your visit. '
          'Authorised administrators can access records to manage the service. '
          'Ratings and review comments can be displayed to other app users.',
    },
    {
      'title': 'Location and maps',
      'body': 'With your permission, KapalTime uses your device location '
          'to find nearby shops and calculate distances. You can still browse '
          'shops without location permission. Place searches may be sent to '
          'Geoapify or Photon. Map tiles are provided by OpenStreetMap. '
          'If you open directions in Google Maps, the selected destination '
          'and your available starting location may be shared with Google Maps.',
    },
    {
      'title': 'Services we use',
      'body': 'Firebase Authentication manages sign-in, and Cloud Firestore '
          'stores application records. Google Sign-In is available as a sign-in '
          'option. Profile photos may be uploaded to Cloudinary. '
          'These services process information to provide the features you use.',
    },
    {
      'title': 'Information on your device',
      'body': 'KapalTime stores account preferences, favourite shops, recently '
          'viewed shops and notification read status on your device. Some '
          'previously loaded information may also be cached for offline use. '
          'Signing out does not necessarily remove all saved local information.',
    },
    // US17, US55, US56: Explain the optional face scan and local storage.
    {
      'title': 'Face Scan and My Styles',
      'body': 'Face Scan asks for your consent before opening the camera. '
          'Face geometry is processed on your device to estimate face shape, '
          'not to identify you. The last photo and result are saved in local '
          'app storage until replaced or deleted in Face Scan. They are not '
          'uploaded by KapalTime. Saved hairstyle choices are stored separately '
          'on your device. Device backups may retain local app data. Signing '
          'out or deleting your account does not automatically erase local scans; '
          'delete them in Face Scan first.',
    },
    {
      'title': 'Managing your privacy',
      'body': 'You can edit your profile, change notification preferences '
          'and manage location and notification permissions in your device '
          'settings. You can also delete your account from Account settings. '
          'Account deletion removes your sign-in account and profile record, '
          'but booking records, reviews, uploaded images and some local data '
          'may remain.',
    },
    {
      'title': 'Changes to this policy',
      'body': 'This policy may be updated as KapalTime adds or changes features. '
          'Please review this screen after app updates.',
    },
  ];
}
