<?php
declare(strict_types=1);

/**
 * POST /api/alerts/{id}/read
 * تعليم تنبيه كمقروء. يتطلّب تسجيل الدخول.
 */

requireLogin();

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('طريقة الطلب غير صحيحة، المطلوب POST', 400);
}

$alertId = (int) route_param('id', '0');
if ($alertId <= 0) {
    fail('معرّف التنبيه غير صالح', 422);
}

$pdo = db();

$exists = $pdo->prepare('SELECT AlertId FROM stockalerts WHERE AlertId = ? LIMIT 1');
$exists->execute([$alertId]);
if ($exists->fetchColumn() === false) {
    fail('التنبيه غير موجود', 404);
}

$update = $pdo->prepare('UPDATE stockalerts SET IsRead = 1, ReadAt = NOW() WHERE AlertId = ?');
$update->execute([$alertId]);

ok([
    'alertId' => $alertId,
], 'تم تعليم التنبيه كمقروء');
