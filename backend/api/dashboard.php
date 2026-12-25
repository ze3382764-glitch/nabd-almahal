<?php
declare(strict_types=1);

/**
 * GET /api/dashboard
 * ملخّص لوحة التحكم. يتطلّب تسجيل الدخول.
 * الربح = مجموع (LineTotal - CostPrice * Quantity) للفواتير المكتملة.
 */

requireLogin();

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    fail('طريقة الطلب غير صحيحة، المطلوب GET', 400);
}

$pdo       = db();
$completed = SALE_STATUS_COMPLETED;

/* إجمالي مبيعات اليوم */
$stmt = $pdo->prepare('SELECT IFNULL(SUM(TotalAmount), 0) FROM sales WHERE Status = ? AND DATE(SaleDate) = CURDATE()');
$stmt->execute([$completed]);
$todaySales = (float) $stmt->fetchColumn();

/* عدد فواتير اليوم */
$stmt = $pdo->prepare('SELECT COUNT(*) FROM sales WHERE Status = ? AND DATE(SaleDate) = CURDATE()');
$stmt->execute([$completed]);
$todayInvoicesCount = (int) $stmt->fetchColumn();

/* صافي ربح اليوم */
$stmt = $pdo->prepare(
    'SELECT IFNULL(SUM(si.LineTotal - si.CostPrice * si.Quantity), 0)
     FROM saleitems si
     JOIN sales s ON s.SaleId = si.SaleId
     WHERE s.Status = ? AND DATE(s.SaleDate) = CURDATE()'
);
$stmt->execute([$completed]);
$todayProfit = (float) $stmt->fetchColumn();

/* عدد المنتجات منخفضة المخزون */
$lowStockCount = (int) $pdo
    ->query('SELECT COUNT(*) FROM products WHERE IsActive = 1 AND CurrentStock <= MinStockLevel')
    ->fetchColumn();

/* أرباح آخر 7 أيام */
$stmt = $pdo->prepare(
    'SELECT DATE(s.SaleDate) AS SaleDay, IFNULL(SUM(si.LineTotal - si.CostPrice * si.Quantity), 0) AS Profit
     FROM saleitems si
     JOIN sales s ON s.SaleId = si.SaleId
     WHERE s.Status = ? AND s.SaleDate >= (CURDATE() - INTERVAL 6 DAY)
     GROUP BY DATE(s.SaleDate)'
);
$stmt->execute([$completed]);

$profitByDay = [];
foreach ($stmt->fetchAll() as $row) {
    $profitByDay[(string) $row['SaleDay']] = (float) $row['Profit'];
}

$weekdayLabels = ['الأحد', 'الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];
$weeklyProfit  = [];
for ($i = 6; $i >= 0; $i--) {
    $date    = date('Y-m-d', strtotime('-' . $i . ' day'));
    $weekday = (int) date('w', strtotime($date));

    $weeklyProfit[] = [
        'dayLabel' => $weekdayLabels[$weekday],
        'amount'   => round($profitByDay[$date] ?? 0.0, 2),
    ];
}

/* آخر الفواتير */
$stmt = $pdo->prepare(
    'SELECT s.InvoiceNumber, s.SaleDate, s.TotalAmount,
            (SELECT COUNT(*) FROM saleitems si WHERE si.SaleId = s.SaleId) AS ItemCount
     FROM sales s
     WHERE s.Status = ?
     ORDER BY s.SaleDate DESC
     LIMIT 5'
);
$stmt->execute([$completed]);

$recentSales = [];
foreach ($stmt->fetchAll() as $row) {
    $recentSales[] = [
        'invoiceNumber' => (string) $row['InvoiceNumber'],
        'time'          => date('H:i', strtotime((string) $row['SaleDate'])),
        'total'         => (float) $row['TotalAmount'],
        'itemCount'     => (int) $row['ItemCount'],
    ];
}

/* المنتجات منخفضة المخزون */
$lowStock = [];
foreach ($pdo->query(
    'SELECT ProductName, CurrentStock, MinStockLevel, Unit
     FROM products
     WHERE IsActive = 1 AND CurrentStock <= MinStockLevel
     ORDER BY CurrentStock ASC
     LIMIT 10'
)->fetchAll() as $row) {
    $lowStock[] = [
        'productName'  => (string) $row['ProductName'],
        'currentStock' => (float) $row['CurrentStock'],
        'minStock'     => (float) $row['MinStockLevel'],
        'unit'         => (string) $row['Unit'],
    ];
}

ok([
    'todaySales'         => round($todaySales, 2),
    'todayProfit'        => round($todayProfit, 2),
    'todayInvoicesCount' => $todayInvoicesCount,
    'lowStockCount'      => $lowStockCount,
    'weeklyProfit'       => $weeklyProfit,
    'recentSales'        => $recentSales,
    'lowStock'           => $lowStock,
], 'تم جلب بيانات لوحة التحكم بنجاح');
