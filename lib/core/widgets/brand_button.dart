import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../theme/app_theme.dart';

/// أنماط الزر الموحّد في تطبيق "نبض المحل".
enum BrandButtonVariant {
  /// زر أساسي أخضر مائي بنص أبيض — للحدث الأهم في الشاشة.
  primary,

  /// زر ثانوي محدود بإطار فاتح.
  outlined,

  /// زر نصّي شفاف.
  ghost,
}

/// زر العلامة التجارية: ارتفاع ثابت 56، انحناء 14، تحويل لطيف عند الضغط،
/// وحالة تحميل لا تُحدث أي قفزة في التنسيق (المحتوى يبقى مكانه في الشجرة).
class BrandButton extends StatefulWidget {
  const BrandButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = BrandButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.expand = true,
    this.height = AppSpacing.controlHeight,
  });

  final String label;
  final VoidCallback? onPressed;
  final BrandButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final bool expand;
  final double height;

  @override
  State<BrandButton> createState() => _BrandButtonState();
}

class _BrandButtonState extends State<BrandButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  void _setPressed(bool value) {
    if (!_enabled) return;
    if (_pressed != value) setState(() => _pressed = value);
  }

  _ButtonSkin get _skin {
    switch (widget.variant) {
      case BrandButtonVariant.primary:
        return const _ButtonSkin(
          background: AppColors.teal,
          foreground: Colors.white,
          border: null,
          shadows: AppColors.softShadow,
        );
      case BrandButtonVariant.outlined:
        return const _ButtonSkin(
          background: AppColors.surface,
          foreground: AppColors.navy,
          border: AppColors.borderStrong,
          shadows: <BoxShadow>[],
        );
      case BrandButtonVariant.ghost:
        return const _ButtonSkin(
          background: Colors.transparent,
          foreground: AppColors.tealDark,
          border: null,
          shadows: <BoxShadow>[],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final skin = _skin;
    final TextStyle textStyle = Theme.of(context)
        .textTheme
        .labelLarge!
        .copyWith(color: skin.foreground);

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: _enabled ? widget.onPressed : null,
        child: AnimatedScale(
          scale: _pressed ? 0.972 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 150),
            opacity: _enabled ? 1 : 0.6,
            child: Container(
              width: widget.expand ? double.infinity : null,
              height: widget.height,
              padding: widget.expand
                  ? null
                  : const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              decoration: BoxDecoration(
                color: skin.background,
                borderRadius: BorderRadius.circular(AppSpacing.radius),
                border: skin.border == null
                    ? null
                    : Border.all(color: skin.border!, width: 1.2),
                boxShadow: skin.shadows,
              ),
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    // المحتوى الثابت (يبقى في الشجرة لمنع قفزة الحجم).
                    AnimatedOpacity(
                      opacity: widget.isLoading ? 0 : 1,
                      duration: const Duration(milliseconds: 150),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (widget.icon != null) ...<Widget>[
                            Icon(widget.icon, size: 20, color: skin.foreground),
                            const SizedBox(width: AppSpacing.sm),
                          ],
                          Text(widget.label, style: textStyle),
                        ],
                      ),
                    ),
                    // مؤشّر التحميل.
                    if (widget.isLoading)
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          valueColor: AlwaysStoppedAnimation<Color>(skin.foreground),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ButtonSkin {
  const _ButtonSkin({
    required this.background,
    required this.foreground,
    required this.border,
    required this.shadows,
  });

  final Color background;
  final Color foreground;
  final Color? border;
  final List<BoxShadow> shadows;
}
