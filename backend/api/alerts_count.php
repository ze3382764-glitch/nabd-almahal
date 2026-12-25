<?php
declare(strict_types=1);

/**
 * GET /api/alerts/count
 * عدد التنبيهات غير المقروءة (لعرض شارة). يتطلّب تسجيل الدخول.
 */

requireLogin();

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    fail('طريقة الطلب غير صحيحة، المطلوب GET', 400);
}

$unread = (int) db()->query('SELECT COUNT(*) FROM stockalerts WHERE IsRead = 0')->fetchColumn();

ok([
    'unread' => $unread,
], 'تم جلب عدد التنبيهات');
