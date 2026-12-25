<?php
declare(strict_types=1);

/**
 * POST /api/users/{id}/reset_password
 * إعادة تعيين كلمة مرور مستخدم. متاح لدورَي Owner و Admin.
 * Body: { newPassword }
 */

requireRole(['Owner', 'Admin']);

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('طريقة الطلب غير صحيحة، المطلوب POST', 400);
}

$id   = (int) route_param('id', '0');
$body = request_body();

$newPassword = (string) ($body['newPassword'] ?? '');

if ($newPassword === '') {
    fail('كلمة المرور الجديدة مطلوبة', 422);
}
if (mb_strlen($newPassword) < 6) {
    fail('كلمة المرور يجب أن تكون 6 أحرف على الأقل', 422);
}

$pdo = db();

$stmt = $pdo->prepare('SELECT UserId FROM users WHERE UserId = ? LIMIT 1');
$stmt->execute([$id]);
if ($stmt->fetchColumn() === false) {
    fail('المستخدم غير موجود', 404);
}

$passwordHash = password_hash($newPassword, PASSWORD_BCRYPT);
$update = $pdo->prepare('UPDATE users SET PasswordHash = ?, UpdatedAt = NOW() WHERE UserId = ?');
$update->execute([$passwordHash, $id]);

ok(['userId' => $id], 'تم إعادة تعيين كلمة المرور بنجاح');
