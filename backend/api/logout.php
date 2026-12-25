<?php
declare(strict_types=1);

/**
 * POST /api/logout
 * إنهاء الجلسة وحذف كوكي PHPSESSID.
 */

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('طريقة الطلب غير صحيحة، المطلوب POST', 400);
}

// تفريغ بيانات الجلسة.
$_SESSION = [];

// حذف كوكي الجلسة من المتصفح.
if (ini_get('session.use_cookies')) {
    $params = session_get_cookie_params();
    setcookie(session_name(), '', [
        'expires'  => time() - 42000,
        'path'     => $params['path'],
        'domain'   => $params['domain'],
        'secure'   => $params['secure'],
        'httponly' => $params['httponly'],
        'samesite' => $params['samesite'] ?? 'Lax',
    ]);
}

session_destroy();

ok(null, 'تم تسجيل الخروج بنجاح');
