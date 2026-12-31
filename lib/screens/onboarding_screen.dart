import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingItem> _items = [
    OnboardingItem(
      title: "CRAFT YOUR IDENTITY",
      description:
          "Build a professional portfolio that resonates with your personal brand using our high-end design engine.",
      icon: Icons.auto_awesome_mosaic_rounded,
    ),
    OnboardingItem(
      title: "REAL-TIME SYNC",
      description:
          "Any changes you make in this app are instantly deployed to your website. Design and management made seamless.",
      icon: Icons.sync_rounded,
    ),
    OnboardingItem(
      title: "AI ASSISTED CONTENT",
      description:
          "Leverage AI to generate compelling descriptions and optimize your skills for maximum impact.",
      icon: Icons.psychology_rounded,
    ),
  ];

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_complete', true);
    if (mounted) {
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.of(context).backgroundColor,
      body: Stack(
        children: [
          // Background Glow
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.of(context).iconRadius),
                color: AppTheme.of(context).primaryColor.withValues(alpha: 0.05),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 40),
                const BrandLogo(size: 80),
                const SizedBox(height: 20),
                Text(
                  "ATOM",
                  style: AppTheme.display(context, fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 12,
                    color: AppTheme.of(context).textPrimary,
                  ),
                ),

                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (index) =>
                        setState(() => _currentPage = index),
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(32),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(AppTheme.of(context).iconRadius),
                                color: AppTheme.of(context).primaryColor
                                    .withValues(alpha: 0.05),
                                border: Border.all(
                                  color: AppTheme.of(context).primaryColor
                                      .withValues(alpha: 0.1),
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                item.icon,
                                size: 64,
                                color: AppTheme.of(context).primaryColor,
                              ),
                            ),
                            const SizedBox(height: 48),
                            Text(
                              item.title,
                              style: AppTheme.display(context, fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.of(context).textPrimary,
                                letterSpacing: 2,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            Text(
                              item.description,
                              style: AppTheme.body(context, fontSize: 16,
                                color: AppTheme.of(context).textSecondary,
                                height: 1.6,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // Footer Actions
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Dots
                      Row(
                        children: List.generate(
                          _items.length,
                          (index) => AnimatedContainer(
                            duration: AppTheme.of(context).motion(context),
                            margin: const EdgeInsets.only(right: 8),
                            height: 6,
                            width: _currentPage == index ? 24 : 6,
                            decoration: BoxDecoration(
                              color: _currentPage == index
                                  ? AppTheme.of(context).primaryColor
                                  : AppTheme.of(context).textSecondary
                                      .withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(AppTheme.of(context).rowGap/4),
                            ),
                          ),
                        ),
                      ),

                      // Button
                      ElevatedButton(
                        onPressed: () {
                          if (_currentPage == _items.length - 1) {
                            _completeOnboarding();
                          } else {
                            _pageController.nextPage(
                              duration: AppTheme.of(context).motion(context),
                              curve: Curves.easeInOutBack,
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.of(context).primaryColor,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 32, vertical: 20),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTheme.of(context).buttonRadius),
                          ),
                        ),
                        child: Text(
                          _currentPage == _items.length - 1
                              ? "GET STARTED"
                              : "NEXT",
                          style: AppTheme.display(context, fontWeight: FontWeight.w900,color:AppTheme.of(context).primaryForeground,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class OnboardingItem {
  final String title;
  final String description;
  final IconData icon;

  OnboardingItem({
    required this.title,
    required this.description,
    required this.icon,
  });
}
