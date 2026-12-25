<?php
declare(strict_types=1);

/**
 * GET /api/reports/summary?from=&to=
 * الأدوار المسموحة: Owner, Admin.
 * ملخّص التقارير في نداء واحد: عدد الفواتير، المبيعات، الأرباح،
 * المصروفات، صافي الربح، ومتوسط الفاتورة.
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

/* عدد الفواتير وإجمالي المبيعات. */
$stmt = $pdo->prepare(
    'SELECT COUNT(*) AS InvoiceCount, IFNULL(SUM(s.TotalAmount), 0) AS TotalSales
     FROM sales s WHERE s.Status = ?' . $rangeSql
);
$stmt->execute(array_merge([$completed], $rangeParams));
$row         = $stmt->fetch();
$invoiceCount = (int) ($row['InvoiceCount'] ?? 0);
$totalSales   = (float) ($row['TotalSales'] ?? 0.0);

/* إجمالي الأرباح. */
$stmt = $pdo->prepare(
    'SELECT IFNULL(SUM(si.LineTotal - si.CostPrice * si.Quantity), 0)
     FROM saleitems si
     JOIN sales s ON s.SaleId = si.SaleId
     WHERE s.Status = ?' . $rangeSql
);
$stmt->execute(array_merge([$completed], $rangeParams));
$totalProfit = (float) $stmt->fetchColumn();

/* إجمالي المصروفات. */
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

$totalSales    = round($totalSales, 2);
$totalProfit   = round($totalProfit, 2);
$totalExpenses = round($totalExpenses, 2);
$netProfit     = round($totalProfit - $totalExpenses, 2);
$avgInvoice    = $invoiceCount > 0 ? round($totalSales / $invoiceCount, 2) : 0.0;

ok([
    'from'          => $from !== '' ? $from : null,
    'to'            => $to !== '' ? $to : null,
    'invoiceCount'  => $invoiceCount,
    'totalSales'    => $totalSales,
    'totalProfit'   => $totalProfit,
    'totalExpenses' => $totalExpenses,
    'netProfit'     => $netProfit,
    'avgInvoice'    => $avgInvoice,
], 'تم جلب ملخّص التقارير بنجاح');
