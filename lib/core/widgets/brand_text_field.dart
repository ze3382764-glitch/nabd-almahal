import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_colors.dart';
import '../theme/app_theme.dart';

/// حقل إدخال يحمل هوية العلامة: وسم فوق الحقل، إطار 1px، وهالة تركيز
/// بلون الإبراز الأخضر المائي، مع رسالة خطأ عربية أنيقة أسفل الحقل.
///
/// الحقل "بسيط" عمدًا: لا يُدير صحّة القيمة بنفسه، بل يستقبل [errorText]
/// من الشاشة الأب، ما يجعل التحقق موحّدًا وقابلًا للاختبار.
class BrandTextField extends StatefulWidget {
  const BrandTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.obscure = false,
    this.prefixIcon,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.autofillHints,
    this.enabled = true,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.maxLines = 1,
    this.required = false,
    this.compact = false,
  });

  final String label;
  final String? hint;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final bool obscure;
  final IconData? prefixIcon;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;
  final bool enabled;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final int maxLines;
  final bool required;

  /// نسخة مضغوطة (بلا وسم علوي وبارتفاع أقصر) — مناسبة لحقول البحث
  /// داخل الترويسات. لا تُغيّر سلوك النسخة الكاملة عند تعطيلها.
  final bool compact;

  @override
  State<BrandTextField> createState() => _BrandTextFieldState();
}

class _BrandTextFieldState extends State<BrandTextField> {
  bool _obscure = false;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _obscure = widget.obscure;
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    if (widget.compact) return _buildCompact(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              widget.label,
              style: text.labelMedium?.copyWith(
                color: AppColors.navy,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (widget.required)
              Text(
                ' *',
                style: text.labelMedium?.copyWith(color: AppColors.error),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Focus(
          onFocusChange: (bool value) => setState(() => _focused = value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radius),
              boxShadow: _focused && !hasError
                  ? <BoxShadow>[
                      BoxShadow(
                        color: AppColors.teal.withValues(alpha: 0.14),
                        blurRadius: 0,
                        spreadRadius: 3,
                      ),
                    ]
                  : null,
            ),
            child: TextField(
              controller: widget.controller,
              enabled: widget.enabled,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              obscureText: _obscure,
              textCapitalization: widget.textCapitalization,
              inputFormatters: widget.inputFormatters,
              maxLines: widget.obscure ? 1 : widget.maxLines,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              autofillHints: widget.autofillHints,
              style: text.bodyLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              cursorColor: AppColors.teal,
              decoration: InputDecoration(
                hintText: widget.hint,
                filled: true,
                fillColor: AppColors.surfaceMuted,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.md,
                ),
                prefixIcon: widget.prefixIcon == null
                    ? null
                    : Icon(
                        widget.prefixIcon,
                        size: 20,
                        color: hasError ? AppColors.error : AppColors.textMuted,
                      ),
                prefixIconConstraints: const BoxConstraints(minWidth: 48),
                suffixIcon: widget.obscure
                    ? IconButton(
                        onPressed: () => setState(() => _obscure = !_obscure),
                        splashRadius: 20,
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 20,
                          color: AppColors.textMuted,
                        ),
                      )
                    : null,
                errorText: null, // نعرض الخطأ يدويًا أسفل الحقل بأناقة.
                border: _border(AppColors.border),
                enabledBorder: _border(AppColors.border),
                disabledBorder: _border(AppColors.border),
                focusedBorder: _border(
                  hasError ? AppColors.error : AppColors.teal,
                  width: 1.6,
                ),
                errorBorder: _border(AppColors.error),
                focusedErrorBorder: _border(AppColors.error, width: 1.6),
                hintStyle: text.bodyMedium?.copyWith(color: AppColors.textMuted),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: hasError
              ? Padding(
                  padding: const EdgeInsets.only(top: 6, right: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 15,
                        color: AppColors.error,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          widget.errorText!,
                          style: text.labelSmall?.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  /// نسخة مضغوطة: بلا وسم علوي وبلا صف خطأ، بارتفاع أقرب إلى 48،
  /// تُستخدم لحقول البحث داخل الترويسات.
  Widget _buildCompact(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    return Focus(
      onFocusChange: (bool value) => setState(() => _focused = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          boxShadow: _focused && !hasError
              ? <BoxShadow>[
                  BoxShadow(
                    color: AppColors.teal.withValues(alpha: 0.14),
                    blurRadius: 0,
                    spreadRadius: 3,
                  ),
                ]
              : null,
        ),
        child: TextField(
          controller: widget.controller,
          enabled: widget.enabled,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          textCapitalization: widget.textCapitalization,
          inputFormatters: widget.inputFormatters,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          autofillHints: widget.autofillHints,
          style: text.bodyMedium?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
          cursorColor: AppColors.teal,
          decoration: InputDecoration(
            isDense: true,
            hintText: widget.hint,
            filled: true,
            fillColor: AppColors.surfaceMuted,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 13,
            ),
            prefixIcon: widget.prefixIcon == null
                ? null
                : Icon(widget.prefixIcon, size: 20, color: AppColors.textMuted),
            prefixIconConstraints: const BoxConstraints(minWidth: 44),
            border: _border(AppColors.border),
            enabledBorder: _border(AppColors.border),
            disabledBorder: _border(AppColors.border),
            focusedBorder: _border(
              hasError ? AppColors.error : AppColors.teal,
              width: 1.6,
            ),
            errorBorder: _border(AppColors.error),
            focusedErrorBorder: _border(AppColors.error, width: 1.6),
            hintStyle: text.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radius),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
