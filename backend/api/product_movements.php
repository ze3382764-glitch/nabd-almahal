<?php
declare(strict_types=1);

/**
 * GET /api/products/{id}/movements?from=&to=&limit=100
 * جلب سجل حركات المخزون لمنتج معيّن مع اسم المستخدم. يتطلّب تسجيل الدخول.
 */

requireLogin();

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    fail('طريقة الطلب غير صحيحة، المطلوب GET', 400);
}

$productId = (int) route_param('id', '0');
if ($productId <= 0) {
    fail('معرّف المنتج غير صالح', 422);
}

$from  = isset($_GET['from']) ? trim((string) $_GET['from']) : '';
$to    = isset($_GET['to']) ? trim((string) $_GET['to']) : '';
$limit = isset($_GET['limit']) && is_numeric($_GET['limit']) ? (int) $_GET['limit'] : 100;

if ($limit <= 0) {
    $limit = 100;
}
if ($limit > 500) {
    $limit = 500;
}

$sql = 'SELECT m.MovementId, m.MovementType, m.Quantity, m.ReferenceType, m.Notes, m.MovementDate,
               u.FullName AS UserName
        FROM inventorymovements m
        LEFT JOIN users u ON u.UserId = m.UserId
        WHERE m.ProductId = ?';
$params = [$productId];

if ($from !== '') {
    if (!valid_date($from)) {
        fail('تاريخ البداية غير صالح', 422);
    }
    $sql .= ' AND m.MovementDate >= ?';
    $params[] = $from . ' 00:00:00';
}

if ($to !== '') {
    if (!valid_date($to)) {
        fail('تاريخ النهاية غير صالح', 422);
    }
    $sql .= ' AND m.MovementDate <= ?';
    $params[] = $to . ' 23:59:59';
}

$sql .= ' ORDER BY m.MovementDate DESC LIMIT ' . $limit;

$stmt = db()->prepare($sql);
$stmt->execute($params);
$rows = $stmt->fetchAll();

$movements = array_map(static function (array $row): array {
    return [
        'movementId'    => (int) $row['MovementId'],
        'movementType'  => (string) $row['MovementType'],
        'quantity'      => (float) $row['Quantity'],
        'referenceType' => $row['ReferenceType'] === null ? null : (string) $row['ReferenceType'],
        'notes'         => $row['Notes'] === null ? null : (string) $row['Notes'],
        'userName'      => $row['UserName'] === null ? null : (string) $row['UserName'],
        'movementDate'  => (string) $row['MovementDate'],
    ];
}, $rows);

ok($movements, 'تم جلب حركات المخزون بنجاح');
