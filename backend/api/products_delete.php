<?php
declare(strict_types=1);

/**
 * DELETE /api/products/{id}
 * الأدوار المسموحة: Owner, InventoryManager.
 * حذف منطقي فقط (IsActive = 0) للحفاظ على تاريخ المبيعات المرتبط بالمنتج.
 */

requireRole(['Owner', 'InventoryManager']);

if ($_SERVER['REQUEST_METHOD'] !== 'DELETE') {
    fail('طريقة الطلب غير صحيحة، المطلوب DELETE', 400);
}

$productId = (int) route_param('id', '0');
if ($productId <= 0) {
    fail('معرّف المنتج غير صالح', 422);
}

$pdo = db();

$exists = $pdo->prepare('SELECT ProductId FROM products WHERE ProductId = ? LIMIT 1');
$exists->execute([$productId]);
if ($exists->fetchColumn() === false) {
    fail('المنتج غير موجود', 404);
}

$update = $pdo->prepare('UPDATE products SET IsActive = 0, UpdatedAt = NOW() WHERE ProductId = ?');
$update->execute([$productId]);

ok([
    'productId' => $productId,
], 'تم إيقاف المنتج');
