<?php
declare(strict_types=1);

/**
 * GET /api/reports/top_products?from=&to=&limit=10&orderBy=qty|value
 * الأدوار المسموحة: Owner, Admin.
 * أكثر المنتجات مبيعًا (كمية أو قيمة).
 */

requireRole(['Owner', 'Admin']);

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    fail('طريقة الطلب غير صحيحة، المطلوب GET', 400);
}

$from    = isset($_GET['from']) ? trim((string) $_GET['from']) : '';
$to      = isset($_GET['to']) ? trim((string) $_GET['to']) : '';
$orderBy = isset($_GET['orderBy']) ? trim((string) $_GET['orderBy']) : 'qty';
$limit   = isset($_GET['limit']) && is_numeric($_GET['limit']) ? (int) $_GET['limit'] : 10;

if ($from !== '' && !valid_date($from)) {
    fail('تاريخ البداية غير صالح', 422);
}
if ($to !== '' && !valid_date($to)) {
    fail('تاريخ النهاية غير صالح', 422);
}

// قائمة بيضاء لعمود الترتيب (لا يمكن تمريره كمعامل مُهيّأ).
$orderColumn = $orderBy === 'value' ? 'TotalRevenue' : 'QuantitySold';

if ($limit <= 0) {
    $limit = 10;
}
if ($limit > 100) {
    $limit = 100;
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

$sql = 'SELECT si.ProductId, p.ProductName,
               IFNULL(SUM(si.Quantity), 0) AS QuantitySold,
               IFNULL(SUM(si.LineTotal), 0) AS TotalRevenue,
               IFNULL(SUM(si.LineTotal - si.CostPrice * si.Quantity), 0) AS TotalProfit
        FROM saleitems si
        JOIN sales s ON s.SaleId = si.SaleId
        JOIN products p ON p.ProductId = si.ProductId
        WHERE s.Status = ?' . $rangeSql . '
        GROUP BY si.ProductId, p.ProductName
        ORDER BY ' . $orderColumn . ' DESC
        LIMIT ' . $limit;

$stmt = db()->prepare($sql);
$stmt->execute(array_merge([$completed], $rangeParams));
$rows = $stmt->fetchAll();

$products = array_map(static function (array $row): array {
    return [
        'productId'    => (int) $row['ProductId'],
        'productName'  => (string) $row['ProductName'],
        'quantitySold' => round((float) $row['QuantitySold'], 2),
        'totalRevenue' => round((float) $row['TotalRevenue'], 2),
        'totalProfit'  => round((float) $row['TotalProfit'], 2),
    ];
}, $rows);

ok($products, 'تم جلب أكثر المنتجات مبيعًا بنجاح');
