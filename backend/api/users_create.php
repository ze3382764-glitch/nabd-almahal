<?php
declare(strict_types=1);

/**
 * POST /api/users
 * إنشاء مستخدم جديد. متاح لدورَي Owner و Admin.
 * Body: { fullName, userName, password, role, email?, phone?, shopName? }
 */

requireRole(['Owner', 'Admin']);

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('طريقة الطلب غير صحيحة، المطلوب POST', 400);
}

/* الأدوار المسموح بإسنادها (تشمل Admin لإدارة النظام). */
const MANAGED_ROLES = ['Owner', 'Cashier', 'InventoryManager', 'Admin'];

$body = request_body();

$fullName = body_str($body, 'fullName');
$userName = body_str($body, 'userName');
$password = (string) ($body['password'] ?? '');
$role     = body_str($body, 'role');
$email    = body_str($body, 'email');
$phone    = body_str($body, 'phone');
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
if (!in_array($role, MANAGED_ROLES, true)) {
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
    $passwordHash = password_hash($password, PASSWORD_BCRYPT);
    $insert = $pdo->prepare(
        'INSERT INTO users (FullName, UserName, Email, Phone, ShopName, PasswordHash, RoleId, IsActive, CreatedAt)
         VALUES (?, ?, ?, ?, ?, ?, ?, 1, NOW())'
    );
    $insert->execute([
        $fullName,
        $userName,
        $email !== '' ? $email : null,
        $phone !== '' ? $phone : null,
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
    error_log('users_create failed: ' . $e->getMessage());
    fail('تعذّر إنشاء المستخدم، حاول مرة أخرى', 500);
}

ok([
    'userId'   => $userId,
    'userName' => $userName,
    'role'     => $role,
], 'تم إنشاء المستخدم بنجاح', 201);
