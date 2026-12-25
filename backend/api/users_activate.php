<?php
declare(strict_types=1);

/**
 * POST /api/users/{id}/activate
 * إعادة تفعيل مستخدم موقوف (IsActive = 1). متاح لدورَي Owner و Admin.
 */

requireRole(['Owner', 'Admin']);

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('طريقة الطلب غير صحيحة، المطلوب POST', 400);
}

$id  = (int) route_param('id', '0');
$pdo = db();

$stmt = $pdo->prepare('SELECT UserId FROM users WHERE UserId = ? LIMIT 1');
$stmt->execute([$id]);
if ($stmt->fetchColumn() === false) {
    fail('المستخدم غير موجود', 404);
}

$update = $pdo->prepare('UPDATE users SET IsActive = 1, UpdatedAt = NOW() WHERE UserId = ?');
$update->execute([$id]);

ok(['userId' => $id, 'isActive' => true], 'تم تفعيل المستخدم بنجاح');
