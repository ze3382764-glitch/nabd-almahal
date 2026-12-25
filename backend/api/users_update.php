<?php
declare(strict_types=1);

/**
 * PUT /api/users/{id}
 * تحديث بيانات مستخدم (بلا كلمة المرور). متاح لدورَي Owner و Admin.
 * Body: { fullName?, userName?, role?, email?, phone?, shopName? }
 */

requireRole(['Owner', 'Admin']);

if ($_SERVER['REQUEST_METHOD'] !== 'PUT') {
    fail('طريقة الطلب غير صحيحة، المطلوب PUT', 400);
}

$id   = (int) route_param('id', '0');
$body = request_body();
$pdo  = db();

/* التحقّق من وجود المستخدم */
$exists = $pdo->prepare('SELECT UserId FROM users WHERE UserId = ? LIMIT 1');
$exists->execute([$id]);
if ($exists->fetchColumn() === false) {
    fail('المستخدم غير موجود', 404);
}

$sets   = [];
$params = [];

if (array_key_exists('fullName', $body)) {
    $fullName = body_str($body, 'fullName');
    if ($fullName === '') {
        fail('الاسم الكامل مطلوب', 422);
    }
    $sets[]   = 'FullName = ?';
    $params[] = $fullName;
}

if (array_key_exists('userName', $body)) {
    $userName = body_str($body, 'userName');
    if ($userName === '') {
        fail('اسم المستخدم مطلوب', 422);
    }
    if (mb_strlen($userName) < 3) {
        fail('اسم المستخدم يجب أن يكون 3 أحرف على الأقل', 422);
    }
    $dup = $pdo->prepare('SELECT UserId FROM users WHERE UserName = ? AND UserId <> ? LIMIT 1');
    $dup->execute([$userName, $id]);
    if ($dup->fetchColumn() !== false) {
        fail('اسم المستخدم مستخدم بالفعل', 422);
    }
    $sets[]   = 'UserName = ?';
    $params[] = $userName;
}

$newRole = null;
if (array_key_exists('role', $body)) {
    $newRole = body_str($body, 'role');
    if (!in_array($newRole, ['Owner', 'Cashier', 'InventoryManager', 'Admin'], true)) {
        fail('الدور غير صحيح', 422);
    }
}

if (array_key_exists('email', $body)) {
    $email    = body_str($body, 'email');
    $sets[]   = 'Email = ?';
    $params[] = $email !== '' ? $email : null;
}

if (array_key_exists('phone', $body)) {
    $phone    = body_str($body, 'phone');
    $sets[]   = 'Phone = ?';
    $params[] = $phone !== '' ? $phone : null;
}

if (array_key_exists('shopName', $body)) {
    $shopName = body_str($body, 'shopName');
    $sets[]   = 'ShopName = ?';
    $params[] = $shopName !== '' ? $shopName : null;
}

if (empty($sets) && $newRole === null) {
    fail('لا توجد حقول للتحديث', 422);
}

try {
    $pdo->beginTransaction();

    /* تغيير الدور مع إنشاء الدور إن لم يكن موجودًا */
    if ($newRole !== null) {
        $roleId = roleIdByName($newRole);
        if ($roleId === null) {
            $insertRole = $pdo->prepare('INSERT INTO roles (RoleName) VALUES (?)');
            $insertRole->execute([$newRole]);
            $roleId = (int) $pdo->lastInsertId();
        }
        $sets[]   = 'RoleId = ?';
        $params[] = $roleId;
    }

    $sets[] = 'UpdatedAt = NOW()';

    $sql = 'UPDATE users SET ' . implode(', ', $sets) . ' WHERE UserId = ?';
    $params[] = $id;

    $update = $pdo->prepare($sql);
    $update->execute($params);

    $pdo->commit();
} catch (Throwable $e) {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log('users_update failed: ' . $e->getMessage());
    fail('تعذّر تحديث المستخدم، حاول مرة أخرى', 500);
}

ok(['userId' => $id], 'تم تحديث بيانات المستخدم بنجاح');
