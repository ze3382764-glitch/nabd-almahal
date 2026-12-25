import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// مستوى قوة كلمة المرور.
enum PasswordStrength { empty, weak, medium, strong }

/// شريط قوة كلمة المرور — ثلاث قِطَع متجاوبة تتلوّن حسب القوة،
/// بدل الشريط الأفقي العام. مصمّم ليعطي إحساسًا بالنبض والتقدّم.
class PasswordStrengthBar extends StatelessWidget {
  const PasswordStrengthBar({super.key, required this.strength});

  final PasswordStrength strength;

  int get _filledCount {
    switch (strength) {
      case PasswordStrength.empty:
        return 0;
      case PasswordStrength.weak:
        return 1;
      case PasswordStrength.medium:
        return 2;
      case PasswordStrength.strong:
        return 3;
    }
  }

  Color get _color {
    switch (strength) {
      case PasswordStrength.empty:
        return AppColors.borderStrong;
      case PasswordStrength.weak:
        return AppColors.error;
      case PasswordStrength.medium:
        return AppColors.warning;
      case PasswordStrength.strong:
        return AppColors.success;
    }
  }

  String get _label {
    switch (strength) {
      case PasswordStrength.empty:
        return '';
      case PasswordStrength.weak:
        return 'ضعيفة';
      case PasswordStrength.medium:
        return 'متوسطة';
      case PasswordStrength.strong:
        return 'قوية';
    }
  }

  /// حساب القوة انطلاقًا من طول كلمة المرور وتنوّع محارفها.
  static PasswordStrength evaluate(String value) {
    if (value.isEmpty) return PasswordStrength.empty;
    int score = 0;
    if (value.length >= 8) score++;
    if (value.length >= 12) score++;
    final bool hasLetter = RegExp(r'[A-Za-zا-ي]').hasMatch(value);
    final bool hasNumber = RegExp(r'\d').hasMatch(value);
    final bool hasSpecial = RegExp(r'[^A-Za-z0-9ا-ي\s]').hasMatch(value);
    if (hasNumber) score++;
    if (hasSpecial) score++;
    if (hasLetter && hasNumber && hasSpecial) score++;

    if (score <= 2) return PasswordStrength.weak;
    if (score <= 4) return PasswordStrength.medium;
    return PasswordStrength.strong;
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: strength == PasswordStrength.empty ? 0 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: List<Widget>.generate(3, (int index) {
              final bool filled = index < _filledCount;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  height: 6,
                  margin: EdgeInsets.only(
                    left: index == 2 ? 0 : 6,
                  ),
                  decoration: BoxDecoration(
                    color: filled ? _color : AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: filled ? _color : AppColors.border,
                      width: 1,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Text(
                'قوة كلمة المرور: ',
                style: text.labelSmall?.copyWith(color: AppColors.textMuted),
              ),
              Text(
                _label,
                style: text.labelSmall?.copyWith(
                  color: _color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
