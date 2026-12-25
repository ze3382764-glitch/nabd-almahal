<?php
declare(strict_types=1);

/**
 * POST /api/signup
 * إنشاء حساب جديد ثم بدء جلسة.
 * Body: { fullName, userName, password, role, shopName? }
 */

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('طريقة الطلب غير صحيحة، المطلوب POST', 400);
}

$body = request_body();

$fullName = body_str($body, 'fullName');
$userName = body_str($body, 'userName');
$password = (string) ($body['password'] ?? '');
$role     = body_str($body, 'role');
$shopName = body_str($body, 'shopName');

/* التحقّق من المدخلات */
if ($fullName === '') {
    fail('الاسم الكامل مطلوب', 422);
}
if ($userName === '') {
    fail('اسم المستخدم مطلوب', 422);
}
if (mb_strlen($userName) < 3) {
    fail('اسم المستخدم يجب أن يكون 3 أحرف على الأقل', 422);
}
if ($password === '') {
    fail('كلمة المرور مطلوبة', 422);
}
if (mb_strlen($password) < 6) {
    fail('كلمة المرور يجب أن تكون 6 أحرف على الأقل', 422);
}
if (!in_array($role, ALLOWED_ROLES, true)) {
    fail('الدور غير صحيح', 422);
}

$pdo = db();

/* التحقّق من تفرّد اسم المستخدم */
$check = $pdo->prepare('SELECT UserId FROM users WHERE UserName = ? LIMIT 1');
$check->execute([$userName]);
if ($check->fetchColumn() !== false) {
    fail('اسم المستخدم مستخدم بالفعل', 422);
}

try {
    $pdo->beginTransaction();

    /* الحصول على معرّف الدور أو إنشاؤه إن لم يكن موجودًا */
    $roleId = roleIdByName($role);
    if ($roleId === null) {
        $insertRole = $pdo->prepare('INSERT INTO roles (RoleName) VALUES (?)');
        $insertRole->execute([$role]);
        $roleId = (int) $pdo->lastInsertId();
    }

    /* إنشاء المستخدم */
    $passwordHash = password_hash($password, PASSWORD_DEFAULT);
    $insert = $pdo->prepare(
        'INSERT INTO users (FullName, UserName, ShopName, PasswordHash, RoleId, IsActive)
         VALUES (?, ?, ?, ?, ?, 1)'
    );
    $insert->execute([
        $fullName,
        $userName,
        $shopName !== '' ? $shopName : null,
        $passwordHash,
        $roleId,
    ]);

    $userId = (int) $pdo->lastInsertId();

    $pdo->commit();
} catch (Throwable $e) {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log('signup failed: ' . $e->getMessage());
    fail('تعذّر إنشاء الحساب، حاول مرة أخرى', 500);
}

/* بدء الجلسة وتخزين بيانات المستخدم */
set_user_session($userId, $role, $fullName, $userName, $shopName);

ok([
    'userId'   => $userId,
    'userName' => $userName,
    'role'     => $role,
], 'تم إنشاء الحساب بنجاح', 201);
