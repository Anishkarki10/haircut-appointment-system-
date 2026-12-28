// Shows the first-launch welcome pages before opening the screen chosen by SplashScreen.
import 'package:flutter/material.dart';

import '../../constants/shared/welcome_walkthrough_content.dart';
import '../../utils/shared/app_preferences.dart';
import '../../widgets/shared/app_logo.dart';
import '../../widgets/shared/app_message.dart';
import '../../widgets/shared/primary_button.dart';
import '../../widgets/shared/walkthrough_page_indicator.dart';
import '../../widgets/shared/welcome_walkthrough_page.dart';

class WelcomeWalkthroughScreen extends StatefulWidget {
  final Widget nextScreen;

  const WelcomeWalkthroughScreen({
    super.key,
    required this.nextScreen,
  });

  @override
  State<WelcomeWalkthroughScreen> createState() =>
      _WelcomeWalkthroughScreenState();
}

class _WelcomeWalkthroughScreenState
    extends State<WelcomeWalkthroughScreen> {
  // Controls the swipeable pages and the Back and Next actions.
  final PageController pageController = PageController();

  // Read the welcome page data from welcome_walkthrough_content.dart.
  final pages = WelcomeWalkthroughContent.pages;

  // Track the visible page for the page indicator and button labels.
  int currentPage = 0;
  // Disable page changes while saving the completion flag.
  bool saving = false;

  // Switch Next to Get Started on the final welcome page.
  bool get isLastPage => currentPage == pages.length - 1;

  @override
  void dispose() {
    // Release the controllers and listeners when this object is disposed.
    pageController.dispose();
    super.dispose();
  }

  // Move between the walkthrough pages.
  void goToPage(int index) {
    if (!pageController.hasClients || saving) return;

    // Respect the device setting by jumping instead of animating.
    if (MediaQuery.disableAnimationsOf(context)) {
      pageController.jumpToPage(index);
    } else {
      pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  // Move forward or finish when the last page is reached.
  Future<void> nextPage() async {
    if (isLastPage) {
      await finishWalkthrough();
    } else {
      goToPage(currentPage + 1);
    }
  }

  // Save completion for both Skip and Get Started.
  Future<void> finishWalkthrough() async {
    if (saving) return;

    setState(() => saving = true);

    try {
      // AppPreferences stores the completion flag locally for the next app launch.
      await AppPreferences.completeWalkthrough();
    } catch (_) {
      // The screen may have closed while waiting for an async request.
      if (!mounted) return;

      setState(() => saving = false);

      // Use the shared AppMessage helper from app_message.dart.
      AppMessage.show(
        context,
        title: 'Unable to continue',
        message: 'Please try again.',
        type: MessageType.error,
      );

      return;
    }

    if (!mounted) return;

    // Continue to the screen selected by the splash screen.
    final destination = widget.nextScreen;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => destination,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !saving,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          // Reuse AppLogo from app_logo.dart.
          title: const AppLogo(showText: false),
          actions: [
            TextButton(
              onPressed: saving ? null : finishWalkthrough,
              child: const Text('Skip'),
            ),
            const SizedBox(width: 12),
          ],
        ),

        body: SafeArea(
          top: false,
          child: Column(
            children: [
              // Allow users to swipe between welcome pages.
              Expanded(
                child: PageView.builder(
                  controller: pageController,
                  itemCount: pages.length,
                  physics: saving
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  // Update the page state after a swipe or button press.
                  onPageChanged: (index) {
                    setState(() => currentPage = index);
                  },
                  itemBuilder: (context, index) {
                    // Reuse WelcomeWalkthroughPage from welcome_walkthrough_page.dart.
                    return WelcomeWalkthroughPage(
                      data: pages[index],
                    );
                  },
                ),
              ),

              // Update the indicator when the page changes.
              WalkthroughPageIndicator(
                pageCount: pages.length,
                currentPage: currentPage,
              ),

              Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: [
                    if (currentPage > 0) ...[
                      TextButton(
                        onPressed: saving
                            ? null
                            : () => goToPage(currentPage - 1),
                        child: const Text('Back'),
                      ),
                      const SizedBox(width: 12),
                    ],

                    Expanded(
                      // Reuse PrimaryButton from primary_button.dart.
                      child: PrimaryButton(
                        label: saving
                            ? 'Saving...'
                            : isLastPage
                            ? 'Get Started'
                            : 'Next',
                        onPressed: saving ? null : nextPage,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}