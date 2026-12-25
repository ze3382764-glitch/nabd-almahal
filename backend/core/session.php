<?php
declare(strict_types=1);

/**
 * إدارة جلسة PHP الأصلية (كوكي PHPSESSID فقط).
 * لا تُستخدم أي رؤوس مصادقة أو رموز أو مفاتيح.
 */

/** بدء الجلسة إن لم تكن مُفعّلة. */
function start_session(): void
{
    if (session_status() === PHP_SESSION_ACTIVE) {
        return;
    }

    session_name(SESSION_NAME);
    session_set_cookie_params([
        'lifetime' => SESSION_LIFETIME,
        'path'     => '/',
        'domain'   => '',
        'secure'   => false,
        'httponly' => true,
        'samesite' => 'Lax',
    ]);

    session_start();
}

/** تخزين بيانات المستخدم في الجلسة بعد تسجيل الدخول/إنشاء الحساب. */
function set_user_session(int $userId, string $role, string $fullName, string $userName, string $shopName): void
{
    session_regenerate_id(true);

    $_SESSION['user_id']   = $userId;
    $_SESSION['role']      = $role;
    $_SESSION['full_name'] = $fullName;
    $_SESSION['user_name'] = $userName;
    $_SESSION['shop_name'] = $shopName;
}
