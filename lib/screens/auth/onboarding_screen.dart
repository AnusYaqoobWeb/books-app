import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/constants.dart';

/// Premium 3-slide onboarding with a top pill indicator, large rounded image
/// containers, elegant typography and a pill-shaped accent button.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final PageController _controller = PageController();
  int _page = 0;

  // -- colour palette (onboarding-specific) --
  static const _bg = Color(0xFFF7F6F2);
  static const _heading = Color(0xFF22252C);
  static const _body = Color(0xFF5C5F63);
  static const _accent = Color(0xFF56622B);
  static const _inactive = Color(0xFFD8D8D4);

  static const _slides = [
    _SlideData(
      title: 'Discover your next\ngreat read.',
      body:
          'Explore a carefully curated collection of books and discover stories you\'ll love.',
      buttonText: 'Continue',
      icon: Icons.auto_stories_rounded,
      gradientColors: [Color(0xFFF0EDE5), Color(0xFFE8E4D8)],
    ),
    _SlideData(
      title: 'Find books\nmade for you.',
      body:
          'Browse your favorite categories, discover new titles, and explore books at your own pace.',
      buttonText: 'Continue',
      icon: Icons.explore_outlined,
      gradientColors: [Color(0xFFE8EBE0), Color(0xFFDDE2D2)],
    ),
    _SlideData(
      title: 'Easy ordering &\ndelivery tracking.',
      body:
          'Choose your favorite books and enjoy a simple, seamless shopping experience from order to delivery.',
      buttonText: 'Get Started',
      icon: Icons.inventory_2_outlined,
      gradientColors: [Color(0xFFE5E8DE), Color(0xFFD5DAC8)],
    ),
  ];

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConfig.onboardingSeenKey, true);
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.home,
      (route) => false,
    );
  }

  void _next() {
    _controller.nextPage(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final topPadding = mq.padding.top;

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // -- Top: indicator row + skip --
            Padding(
              padding: EdgeInsets.only(
                top: topPadding + 12,
                left: 24,
                right: 24,
              ),
              child: Row(
                children: [
                  // Pill indicators
                  ...List.generate(_slides.length, (i) {
                    final isActive = i == _page;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeInOut,
                      margin: const EdgeInsets.only(right: 8),
                      width: isActive ? 36 : 14,
                      height: 5,
                      decoration: BoxDecoration(
                        color: isActive ? _accent : _inactive,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    );
                  }),
                  const Spacer(),
                  GestureDetector(
                    onTap: _finish,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 250),
                      opacity: _page == _slides.length - 1 ? 0.0 : 1.0,
                      child: const Text(
                        'Skip',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: _body,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // -- PageView --
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) {
                  final slide = _slides[i];
                  return _OnboardingPage(
                    slide: slide,
                    pageIndex: i,
                    totalPages: _slides.length,
                  );
                },
              ),
            ),

            // -- Bottom button --
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 36),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: _PillButton(
                  label: _slides[_page].buttonText,
                  onTap: _page == _slides.length - 1 ? _finish : _next,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Data model
// ---------------------------------------------------------------------------

class _SlideData {
  const _SlideData({
    required this.title,
    required this.body,
    required this.buttonText,
    required this.icon,
    required this.gradientColors,
  });

  final String title;
  final String body;
  final String buttonText;
  final IconData icon;
  final List<Color> gradientColors;
}

// ---------------------------------------------------------------------------
// Single onboarding page
// ---------------------------------------------------------------------------

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.slide,
    required this.pageIndex,
    required this.totalPages,
  });

  final _SlideData slide;
  final int pageIndex;
  final int totalPages;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        children: [
          const Spacer(flex: 2),

          // -- Large rounded image card --
          _ImageCard(slide: slide),

          const Spacer(flex: 2),

          // -- Title --
          Text(
            slide.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: _OnboardingScreenState._heading,
              height: 1.25,
              letterSpacing: -0.3,
            ),
          ),

          const SizedBox(height: 16),

          // -- Description --
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              slide.body,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w400,
                color: _OnboardingScreenState._body,
                height: 1.6,
              ),
            ),
          ),

          const Spacer(flex: 3),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Image card with gradient background and icon
// ---------------------------------------------------------------------------

class _ImageCard extends StatelessWidget {
  const _ImageCard({required this.slide});

  final _SlideData slide;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 260,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: slide.gradientColors,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Decorative circles
              Positioned(
                top: -30,
                right: -20,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
              ),
              Positioned(
                bottom: -20,
                left: -10,
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
              ),
              // Central icon
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Icon(
                  slide.icon,
                  size: 52,
                  color: _OnboardingScreenState._accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pill-shaped primary button
// ---------------------------------------------------------------------------

class _PillButton extends StatefulWidget {
  const _PillButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_PillButton> createState() => _PillButtonState();
}

class _PillButtonState extends State<_PillButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          decoration: BoxDecoration(
            color: _OnboardingScreenState._accent,
            borderRadius: BorderRadius.circular(50),
            boxShadow: [
              BoxShadow(
                color: _OnboardingScreenState._accent.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
