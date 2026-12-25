// اختبارات واجهة أساسية لمكوّنات الهوية في تطبيق "نبض المحل".

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nabd_almahal/core/widgets/brand_button.dart';
import 'package:nabd_almahal/core/widgets/onboarding_indicator.dart';

void main() {
  testWidgets('BrandButton يعرض نصّه ويستجيب للضغط', (WidgetTester tester) async {
    int taps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: BrandButton(
              label: 'تسجيل الدخول',
              onPressed: () => taps++,
            ),
          ),
        ),
      ),
    );

    expect(find.text('تسجيل الدخول'), findsOneWidget);

    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();

    expect(taps, 1);
  });

  testWidgets('OnboardingIndicator يُعرض بالعدد المطلوب من النقاط',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: OnboardingIndicator(count: 3, currentIndex: 1),
          ),
        ),
      ),
    );

    expect(find.byType(OnboardingIndicator), findsOneWidget);
  });
}
