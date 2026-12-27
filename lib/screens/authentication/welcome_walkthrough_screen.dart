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
  final PageController pageController = PageController();

  final pages = WelcomeWalkthroughContent.pages;

  int currentPage = 0;
  bool saving = false;

  bool get isLastPage => currentPage == pages.length - 1;

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }

  // Move between the walkthrough pages.
  void goToPage(int index) {
    if (!pageController.hasClients || saving) return;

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
      await AppPreferences.completeWalkthrough();
    } catch (_) {
      if (!mounted) return;

      setState(() => saving = false);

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
                  onPageChanged: (index) {
                    setState(() => currentPage = index);
                  },
                  itemBuilder: (context, index) {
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