<?php
declare(strict_types=1);

/**
 * GET /api/reports/sales_by_day?from=&to=
 * الأدوار المسموحة: Owner, Admin.
 * يُعيد مصفوفة مبيعات وأرباح مجمّعة حسب اليوم.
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

/*
 * نستخدم استعلامًا فرعيًا حتى لا تتضاعف قيمة الفاتورة عند ضمّ عناصرها،
 * فنحسب ربح كل فاتورة عبر استعلام فرعي منفصل.
 */
$sql = 'SELECT d.SaleDay,
               COUNT(*) AS InvoiceCount,
               IFNULL(SUM(d.DaySales), 0) AS TotalSales,
               IFNULL(SUM(d.DayProfit), 0) AS TotalProfit
        FROM (
            SELECT DATE(s.SaleDate) AS SaleDay,
                   s.TotalAmount AS DaySales,
                   (SELECT IFNULL(SUM(si.LineTotal - si.CostPrice * si.Quantity), 0)
                    FROM saleitems si WHERE si.SaleId = s.SaleId) AS DayProfit
            FROM sales s
            WHERE s.Status = ?' . $rangeSql . '
        ) d
        GROUP BY d.SaleDay
        ORDER BY d.SaleDay ASC';

$stmt = db()->prepare($sql);
$stmt->execute(array_merge([$completed], $rangeParams));
$rows = $stmt->fetchAll();

$days = array_map(static function (array $row): array {
    return [
        'date'         => (string) $row['SaleDay'],
        'invoiceCount' => (int) $row['InvoiceCount'],
        'totalSales'   => round((float) $row['TotalSales'], 2),
        'totalProfit'  => round((float) $row['TotalProfit'], 2),
    ];
}, $rows);

ok($days, 'تم جلب مبيعات الأيام بنجاح');
