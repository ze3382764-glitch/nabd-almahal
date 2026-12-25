<?php
declare(strict_types=1);

/**
 * POST /api/login
 * Body: { userName, password }
 */

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('طريقة الطلب غير صحيحة، المطلوب POST', 400);
}

$body = request_body();

$userName = body_str($body, 'userName');
$password = (string) ($body['password'] ?? '');

if ($userName === '' || $password === '') {
    fail('اسم المستخدم وكلمة المرور مطلوبان', 422);
}

$pdo = db();

$stmt = $pdo->prepare(
    'SELECT UserId, FullName, UserName, ShopName, PasswordHash, RoleId, IsActive
     FROM users WHERE UserName = ? LIMIT 1'
);
$stmt->execute([$userName]);
$user = $stmt->fetch();

if (!$user || !password_verify($password, (string) $user['PasswordHash'])) {
    fail('اسم المستخدم أو كلمة المرور غير صحيحة', 401);
}

if ((int) $user['IsActive'] !== 1) {
    fail('الحساب غير مُفعّل، يرجى التواصل مع المسؤول', 403);
}

$role = roleNameById((int) $user['RoleId']);
if ($role === null) {
    fail('تعذّر تحديد دور المستخدم', 500);
}

/* تحديث وقت آخر تسجيل دخول */
$update = $pdo->prepare('UPDATE users SET LastLoginAt = NOW() WHERE UserId = ?');
$update->execute([(int) $user['UserId']]);

$fullName = (string) $user['FullName'];
$shopName = (string) ($user['ShopName'] ?? '');

/* بدء الجلسة وتخزين بيانات المستخدم */
set_user_session((int) $user['UserId'], $role, $fullName, (string) $user['UserName'], $shopName);

ok([
    'userId'   => (int) $user['UserId'],
    'fullName' => $fullName,
    'userName' => (string) $user['UserName'],
    'role'     => $role,
    'shopName' => $shopName,
], 'تم تسجيل الدخول بنجاح');
