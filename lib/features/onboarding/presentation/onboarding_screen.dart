// features/onboarding/presentation/onboarding_screen.dart
import 'package:flutter/material.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand_button.dart';
import '../../../core/widgets/onboarding_indicator.dart';
import 'widgets/onboarding_slide.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _index = 0;

  static const List<_SlideData> _slides = <_SlideData>[
    _SlideData(
      title: 'أدر مبيعاتك بدقة',
      body: 'سجّل الفواتير واعرف أرباحك اليومية في ثوانٍ، لتبقى كل عملية بيع '
          'تحت السيطرة وواضحة أمامك.',
    ),
    _SlideData(
      title: 'راقب مخزونك لحظة بلحظة',
      body: 'تنبيهات فورية قبل نفاد أي صنف، مع متابعة الكميات ومواعيد إعادة '
          'الطلب حتى لا تخسر بيعًا بسبب نقص المخزون.',
    ),
    _SlideData(
      title: 'توقّع مبيعاتك بذكاء',
      body: 'توقّعات للأيام القادمة مبنية على بيانات محلك الحقيقية، لتشتري '
          'بذكاء وتبيع بثقة وتتجنّب الركود.',
    ),
  ];

  bool get _isLast => _index == _slides.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    // await AppPrefs.markOnboardingSeen();
    if (!mounted) return;
    AppRoutes.goLogin(context);
  }

  void _next() {
    if (_isLast) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 460),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Align(
                alignment: Alignment.topLeft,
                child: TextButton(
                  onPressed: _finish,
                  child: const Text('تخطي'),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (int index) => setState(() => _index = index),
                itemBuilder: (BuildContext context, int i) {
                  return AnimatedBuilder(
                    animation: _controller,
                    builder: (BuildContext context, Widget? child) {
                      double delta = 0;
                      if (_controller.hasClients &&
                          _controller.position.hasContentDimensions) {
                        delta = (_controller.page ?? _index.toDouble()) - i;
                      }
                      final double opacity =
                          (1 - delta.abs() * 0.7).clamp(0.0, 1.0);
                      return OnboardingSlide(
                        index: i,
                        title: _slides[i].title,
                        body: _slides[i].body,
                        parallax: delta.clamp(-1.0, 1.0),
                        opacity: opacity,
                      );
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                children: <Widget>[
                  OnboardingIndicator(
                    count: _slides.length,
                    currentIndex: _index,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BrandButton(
                    label: _isLast ? 'ابدأ الآن' : 'التالي',
                    onPressed: _next,
                    icon: _isLast ? null : Icons.arrow_back_rounded,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideData {
  const _SlideData({required this.title, required this.body});

  final String title;
  final String body;
}
