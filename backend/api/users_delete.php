<?php
declare(strict_types=1);

/**
 * DELETE /api/users/{id}
 * إيقاف مستخدم (حذف منطقي: IsActive = 0). متاح لدورَي Owner و Admin.
 */

requireRole(['Owner', 'Admin']);

if ($_SERVER['REQUEST_METHOD'] !== 'DELETE') {
    fail('طريقة الطلب غير صحيحة، المطلوب DELETE', 400);
}

$id = (int) route_param('id', '0');

/* منع المستخدم من إيقاف حسابه الحالي */
if ($id === (int) ($_SESSION['user_id'] ?? 0)) {
    fail('لا يمكنك إيقاف حسابك الحالي', 400);
}

$pdo = db();

$stmt = $pdo->prepare('SELECT UserId FROM users WHERE UserId = ? LIMIT 1');
$stmt->execute([$id]);
if ($stmt->fetchColumn() === false) {
    fail('المستخدم غير موجود', 404);
}

$update = $pdo->prepare('UPDATE users SET IsActive = 0, UpdatedAt = NOW() WHERE UserId = ?');
$update->execute([$id]);

ok(['userId' => $id], 'تم إيقاف المستخدم');
