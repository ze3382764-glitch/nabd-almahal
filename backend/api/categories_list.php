<?php
declare(strict_types=1);

/**
 * GET /api/categories
 * جلب تصنيفات المنتجات. يتطلّب تسجيل الدخول.
 */

requireLogin();

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    fail('طريقة الطلب غير صحيحة، المطلوب GET', 400);
}

$rows = db()->query('SELECT CategoryId, CategoryName FROM categories ORDER BY CategoryName ASC')->fetchAll();

$categories = array_map(static function (array $row): array {
    return [
        'categoryId'   => (int) $row['CategoryId'],
        'categoryName' => (string) $row['CategoryName'],
    ];
}, $rows);

ok($categories, 'تم جلب التصنيفات بنجاح');
