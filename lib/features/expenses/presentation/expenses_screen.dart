// features/expenses/presentation/expenses_screen.dart
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/brand_button.dart';
import '../../../core/widgets/brand_snackbar.dart';
import '../../../core/widgets/brand_text_field.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../forbidden/presentation/forbidden_screen.dart';
import '../data/models/expense_model.dart';
import '../data/repositories/expenses_repository.dart';

/// شاشة المصروفات: تسجيل مصاريف المحل (إيجار، كهرباء، رواتب …).
///
/// متاحة لدور صاحب المحل فقط — يُتحقّق من الصلاحية داخل الشاشة أيضًا
/// (بالإضافة إلى حاجب الراوتر) فلا تظهر لغير المصرّح لهم.
class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  /// تصنيفات المصروف (تُرسل نصًا عربيًا كما يتوقّعه الخادم).
  static const List<String> _categories = <String>[
    'إيجار',
    'كهرباء',
    'رواتب',
    'نقل',
    'أخرى',
  ];

  final ExpensesRepository _repository = ExpensesApiRepository();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  DateTime _date = DateTime.now();
  String _category = _categories.first;
  String? _amountError;
  bool _saving = false;

  List<Expense> _expenses = const <Expense>[];
  bool _loadingExpenses = true;
  String? _expensesError;

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  /// يجلب أحدث المصروفات لعرضها أعلى النموذج.
  Future<void> _loadExpenses() async {
    setState(() {
      _loadingExpenses = true;
      _expensesError = null;
    });
    try {
      final List<Expense> expenses = await _repository.fetchExpenses();
      if (!mounted) return;
      setState(() {
        _expenses = expenses;
        _loadingExpenses = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _expensesError = error.message;
        _loadingExpenses = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_saving) return;

    final String? amountError = Validators.validAmount(_amountController.text);
    setState(() => _amountError = amountError);
    if (amountError != null) return;

    setState(() => _saving = true);
    try {
      await _repository.saveExpense(
        expenseDate: formatApiDate(_date),
        category: _category,
        amount: num.tryParse(_amountController.text.trim())?.toDouble() ?? 0,
        description: _descriptionController.text.trim(),
      );
      if (!mounted) return;
      showBrandSnackBar(
        context,
        'تم حفظ المصروف بنجاح',
        type: BrandSnackType.success,
      );
      // نُبقي التاريخ والتصنيف ونفرّغ المبلغ والوصف لإدخال مصروف جديد.
      _amountController.clear();
      _descriptionController.clear();
      // تحديث قائمة المصروفات أعلى النموذج.
      await _loadExpenses();
    } on ApiException catch (error) {
      if (!mounted) return;
      showBrandSnackBar(context, error.message, type: BrandSnackType.error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AppPermissions.canCurrent(AppAction.viewExpenses)) {
      return const ForbiddenScreen();
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.teal,
          onRefresh: _loadExpenses,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildHeader(),
                const SizedBox(height: AppSpacing.lg),
                _buildExpensesList(),
                const SizedBox(height: AppSpacing.lg),
                _buildDateField(),
                const SizedBox(height: AppSpacing.md + 4),
                _CategoryDropdown(
                  value: _category,
                  options: _categories,
                  onChanged: (String value) => setState(() => _category = value),
                ),
                const SizedBox(height: AppSpacing.md + 4),
                BrandTextField(
                  label: 'المبلغ',
                  hint: '0',
                  controller: _amountController,
                  prefixIcon: Icons.payments_outlined,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  errorText: _amountError,
                  required: true,
                  onChanged: (_) {
                    if (_amountError != null) {
                      setState(() => _amountError = null);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md + 4),
                BrandTextField(
                  label: 'الوصف (اختياري)',
                  hint: 'مثال: إيجار المحل — ديسمبر',
                  controller: _descriptionController,
                  prefixIcon: Icons.notes_rounded,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: AppSpacing.xl),
                BrandButton(
                  label: 'حفظ المصروف',
                  icon: Icons.check_rounded,
                  onPressed: _submit,
                  isLoading: _saving,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// قسم «أحدث المصروفات» أعلى النموذج.
  Widget _buildExpensesList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionHeader(
          title: 'أحدث المصروفات',
          icon: Icons.receipt_long_outlined,
          actionLabel: 'تحديث',
          onAction: _loadExpenses,
        ),
        const SizedBox(height: AppSpacing.sm + 4),
        if (_loadingExpenses)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
            ),
          )
        else if (_expensesError != null)
          EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'تعذّر تحميل المصروفات',
            message: _expensesError,
            actionLabel: 'إعادة المحاولة',
            onAction: _loadExpenses,
          )
        else if (_expenses.isEmpty)
          const EmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: 'لا مصروفات مسجّلة',
            message: 'ستظهر المصروفات التي تسجّلها هنا.',
          )
        else
          for (int i = 0; i < _expenses.length; i++) ...<Widget>[
            _ExpenseTile(expense: _expenses[i]),
            if (i != _expenses.length - 1)
              const SizedBox(height: AppSpacing.sm + 4),
          ],
      ],
    );
  }

  Widget _buildHeader() {
    final TextTheme text = Theme.of(context).textTheme;
    // يظهر زر الرجوع فقط عند الوصول كمسار مدفوع (لا عند عرضه كتبويب).
    final bool canPop = Navigator.of(context).canPop();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (canPop)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_forward_rounded),
              color: AppColors.navy,
              tooltip: 'رجوع',
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'المصروفات',
          style: text.headlineSmall?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text('سجّل مصاريف المحل لتتبّع الأرباح بدقّة', style: text.bodySmall),
      ],
    );
  }

  Widget _buildDateField() {
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'التاريخ',
          style: text.labelMedium?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        GestureDetector(
          onTap: _pickDate,
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: AppSpacing.controlHeight,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppSpacing.radius),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 20,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: AppSpacing.sm + 2),
                Text(
                  formatDate(_date),
                  style: text.bodyLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.expand_more_rounded,
                  size: 22,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// قائمة منسدلة مخصّصة بهوية العلامة لاختيار تصنيف المصروف.
class _CategoryDropdown extends StatelessWidget {
  const _CategoryDropdown({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'التصنيف',
          style: text.labelMedium?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          height: AppSpacing.controlHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              borderRadius: BorderRadius.circular(AppSpacing.radius),
              dropdownColor: AppColors.surface,
              icon: const Icon(
                Icons.expand_more_rounded,
                color: AppColors.textMuted,
              ),
              style: text.bodyLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              items: <DropdownMenuItem<String>>[
                for (final String option in options)
                  DropdownMenuItem<String>(
                    value: option,
                    child: Text(option),
                  ),
              ],
              onChanged: (String? selected) {
                if (selected != null) onChanged(selected);
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// عنصر مصروف واحد: أيقونة التصنيف + الوصف + المبلغ + التاريخ + المستخدم.
class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({required this.expense});

  final Expense expense;

  /// أيقونة مناسبة لكل تصنيف مصروف معروف (وإلا أيقونة عامة).
  IconData get _icon {
    switch (expense.category) {
      case 'إيجار':
        return Icons.home_work_outlined;
      case 'كهرباء':
        return Icons.bolt_outlined;
      case 'رواتب':
        return Icons.badge_outlined;
      case 'نقل':
        return Icons.local_shipping_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String subtitle = expense.description.isNotEmpty
        ? expense.description
        : expense.category;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.navy.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(_icon, size: 20, color: AppColors.navy),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  expense.category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall,
                  ),
                ],
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    Text(
                      expense.date == null ? '' : formatDate(expense.date!),
                      style: text.labelSmall,
                    ),
                    if (expense.userName != null) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      const Icon(
                        Icons.person_outline_rounded,
                        size: 13,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          expense.userName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelSmall,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            formatCurrency(expense.amount),
            style: text.titleSmall?.copyWith(
              color: AppColors.error,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
