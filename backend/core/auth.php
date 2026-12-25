<?php
declare(strict_types=1);

/**
 * المصادقة عبر الجلسة فقط.
 */

/** هل المستخدم مسجّل الدخول؟ */
function isLoggedIn(): bool
{
    return isset($_SESSION['user_id']);
}

/** إنهاء الطلب بـ 401 إذا لم يكن المستخدم مسجّلًا. */
function requireLogin(): void
{
    if (!isLoggedIn()) {
        fail('يجب تسجيل الدخول أولًا', 401);
    }
}

/** التأكّد من أن دور المستخدم ضمن الأدوار المسموحة، وإلا 403. */
function requireRole(array $allowedRoles): void
{
    requireLogin();

    $role = (string) ($_SESSION['role'] ?? '');

    if (!in_array($role, $allowedRoles, true)) {
        fail('غير مصرّح لك بالوصول إلى هذا الإجراء', 403);
    }
}

/** بيانات المستخدم الحالي من الجلسة. */
function current_user(): array
{
    return [
        'userId'   => $_SESSION['user_id'] ?? null,
        'userName' => $_SESSION['user_name'] ?? null,
        'fullName' => $_SESSION['full_name'] ?? null,
        'role'     => $_SESSION['role'] ?? null,
        'shopName' => $_SESSION['shop_name'] ?? null,
    ];
}
