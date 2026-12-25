<?php
declare(strict_types=1);

/**
 * GET /api/alerts?isRead=0&limit=100
 * جلب تنبيهات المخزون مع اسم المنتج. يتطلّب تسجيل الدخول.
 */

requireLogin();

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    fail('طريقة الطلب غير صحيحة، المطلوب GET', 400);
}

$limit = isset($_GET['limit']) && is_numeric($_GET['limit']) ? (int) $_GET['limit'] : 100;
if ($limit <= 0) {
    $limit = 100;
}
if ($limit > 500) {
    $limit = 500;
}

$sql        = 'SELECT a.AlertId, a.ProductId, p.ProductName, a.AlertType, a.Message, a.IsRead, a.CreatedAt
               FROM stockalerts a
               LEFT JOIN products p ON p.ProductId = a.ProductId
               WHERE 1 = 1';
$params     = [];

if (isset($_GET['isRead']) && is_numeric($_GET['isRead'])) {
    $sql .= ' AND a.IsRead = ?';
    $params[] = (int) $_GET['isRead'] === 1 ? 1 : 0;
}

$sql .= ' ORDER BY a.CreatedAt DESC LIMIT ' . $limit;

$stmt = db()->prepare($sql);
$stmt->execute($params);
$rows = $stmt->fetchAll();

$alerts = array_map(static function (array $row): array {
    return [
        'alertId'     => (int) $row['AlertId'],
        'productId'   => $row['ProductId'] === null ? null : (int) $row['ProductId'],
        'productName' => $row['ProductName'] === null ? null : (string) $row['ProductName'],
        'alertType'   => (string) $row['AlertType'],
        'message'     => (string) $row['Message'],
        'isRead'      => (int) $row['IsRead'] === 1,
        'createdAt'   => (string) $row['CreatedAt'],
    ];
}, $rows);

ok($alerts, 'تم جلب التنبيهات بنجاح');
