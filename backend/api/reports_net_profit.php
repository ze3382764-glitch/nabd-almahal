<?php
declare(strict_types=1);

/**
 * GET /api/reports/net_profit?from=&to=
 * الأدوار المسموحة: Owner, Admin.
 * يحسب: إجمالي المبيعات، تكلفة البضاعة المباعة (COGS)، الربح الإجمالي،
 * إجمالي المصروفات، صافي الربح، ونسبة هامش الربح.
 */

requireRole(['Owner', 'Admin']);

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    fail('طريقة الطلب غير صحيحة، المطلوب GET', 400);
}

$from = isset($_GET['from']) ? trim((string) $_GET['from']) : '';
$to   = isset($_GET['to']) ? trim((string) $_GET['to']) : '';

if ($from !== '' && !valid_date($from)) {
    fail('تاريخ البداية غير صالح', 422);
}
if ($to !== '' && !valid_date($to)) {
    fail('تاريخ النهاية غير صالح', 422);
}

$pdo       = db();
$completed = SALE_STATUS_COMPLETED;

$rangeSql    = '';
$rangeParams = [];
if ($from !== '') {
    $rangeSql .= ' AND s.SaleDate >= ?';
    $rangeParams[] = $from . ' 00:00:00';
}
if ($to !== '') {
    $rangeSql .= ' AND s.SaleDate <= ?';
    $rangeParams[] = $to . ' 23:59:59';
}

/* إجمالي المبيعات (الفواتير المكتملة). */
$stmt = $pdo->prepare(
    'SELECT IFNULL(SUM(s.TotalAmount), 0) FROM sales s WHERE s.Status = ?' . $rangeSql
);
$stmt->execute(array_merge([$completed], $rangeParams));
$grossSales = (float) $stmt->fetchColumn();

/* تكلفة البضاعة المباعة (COGS). */
$stmt = $pdo->prepare(
    'SELECT IFNULL(SUM(si.Quantity * si.CostPrice), 0)
     FROM saleitems si
     JOIN sales s ON s.SaleId = si.SaleId
     WHERE s.Status = ?' . $rangeSql
);
$stmt->execute(array_merge([$completed], $rangeParams));
$cogs = (float) $stmt->fetchColumn();

/* إجمالي المصروفات ضمن النطاق. */
$expenseSql    = 'SELECT IFNULL(SUM(Amount), 0) FROM expenses WHERE 1 = 1';
$expenseParams = [];
if ($from !== '') {
    $expenseSql .= ' AND ExpenseDate >= ?';
    $expenseParams[] = $from;
}
if ($to !== '') {
    $expenseSql .= ' AND ExpenseDate <= ?';
    $expenseParams[] = $to;
}
$stmt = $pdo->prepare($expenseSql);
$stmt->execute($expenseParams);
$totalExpenses = (float) $stmt->fetchColumn();

$grossSales    = round($grossSales, 2);
$cogs          = round($cogs, 2);
$grossProfit   = round($grossSales - $cogs, 2);
$totalExpenses = round($totalExpenses, 2);
$netProfit     = round($grossProfit - $totalExpenses, 2);
$profitMargin  = $grossSales > 0 ? round(($netProfit / $grossSales) * 100, 2) : 0.0;

ok([
    'from'                => $from !== '' ? $from : null,
    'to'                  => $to !== '' ? $to : null,
    'grossSales'          => $grossSales,
    'cogs'                => $cogs,
    'grossProfit'         => $grossProfit,
    'totalExpenses'       => $totalExpenses,
    'netProfit'           => $netProfit,
    'profitMarginPercent' => $profitMargin,
], 'تم حساب صافي الربح بنجاح');
