<?php
declare(strict_types=1);

/**
 * GET /api/sales_list?from=&to=&limit=
 * جلب الفواتير مع عدد العناصر. يتطلّب تسجيل الدخول.
 */

requireLogin();

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    fail('طريقة الطلب غير صحيحة، المطلوب GET', 400);
}

$from  = isset($_GET['from']) ? trim((string) $_GET['from']) : '';
$to    = isset($_GET['to']) ? trim((string) $_GET['to']) : '';
$limit = isset($_GET['limit']) && is_numeric($_GET['limit']) ? (int) $_GET['limit'] : 50;

if ($limit <= 0) {
    $limit = 50;
}
if ($limit > 500) {
    $limit = 500;
}

$sql = 'SELECT s.SaleId, s.InvoiceNumber, s.CustomerName, s.SaleDate, s.TotalAmount,
               s.PaidAmount, s.ChangeAmount, s.PaymentMethod, s.Status,
               (SELECT COUNT(*) FROM saleitems si WHERE si.SaleId = s.SaleId) AS ItemCount
        FROM sales s
        WHERE 1 = 1';
$params = [];

if ($from !== '') {
    if (!valid_date($from)) {
        fail('تاريخ البداية غير صالح', 422);
    }
    $sql .= ' AND s.SaleDate >= ?';
    $params[] = $from . ' 00:00:00';
}

if ($to !== '') {
    if (!valid_date($to)) {
        fail('تاريخ النهاية غير صالح', 422);
    }
    $sql .= ' AND s.SaleDate <= ?';
    $params[] = $to . ' 23:59:59';
}

// قيمة limit عدد صحيح تم التحقّق منه أعلاه، لذا يُدمج مباشرة.
$sql .= ' ORDER BY s.SaleDate DESC LIMIT ' . $limit;

$stmt = db()->prepare($sql);
$stmt->execute($params);
$rows = $stmt->fetchAll();

$sales = array_map(static function (array $row): array {
    return [
        'saleId'        => (int) $row['SaleId'],
        'invoiceNumber' => (string) $row['InvoiceNumber'],
        'customerName'  => $row['CustomerName'] === null ? null : (string) $row['CustomerName'],
        'saleDate'      => (string) $row['SaleDate'],
        'total'         => (float) $row['TotalAmount'],
        'paidAmount'    => (float) $row['PaidAmount'],
        'changeAmount'  => (float) $row['ChangeAmount'],
        'paymentMethod' => (string) $row['PaymentMethod'],
        'status'        => (string) $row['Status'],
        'itemCount'     => (int) $row['ItemCount'],
    ];
}, $rows);

ok($sales, 'تم جلب الفواتير بنجاح');
