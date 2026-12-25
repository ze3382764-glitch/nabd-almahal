<?php
declare(strict_types=1);

/**
 * PUT /api/products/{id}
 * الأدوار المسموحة: Owner, InventoryManager.
 * Body: { sku, productName, categoryId?, unit, costPrice, sellingPrice, minStockLevel, barcode? }
 * ملاحظة: لا يُعدّل المخزون هنا؛ يُضبط لاحقًا عبر UC-02 (adjust_stock).
 */

requireRole(['Owner', 'InventoryManager']);

if ($_SERVER['REQUEST_METHOD'] !== 'PUT') {
    fail('طريقة الطلب غير صحيحة، المطلوب PUT', 400);
}

$productId = (int) route_param('id', '0');
if ($productId <= 0) {
    fail('معرّف المنتج غير صالح', 422);
}

$body = request_body();

$sku          = body_str($body, 'sku');
$productName  = body_str($body, 'productName');
$unit         = body_str($body, 'unit');
$barcode      = body_str($body, 'barcode');
$costPrice    = body_num($body, 'costPrice', 0.0);
$sellingPrice = body_num($body, 'sellingPrice', 0.0);
$minStock     = body_num($body, 'minStockLevel', 0.0);

$categoryId = null;
if (isset($body['categoryId']) && is_numeric($body['categoryId']) && (int) $body['categoryId'] > 0) {
    $categoryId = (int) $body['categoryId'];
}

if ($sku === '') {
    fail('رمز المنتج (SKU) مطلوب', 422);
}
if ($productName === '') {
    fail('اسم المنتج مطلوب', 422);
}
if ($unit === '') {
    fail('وحدة القياس مطلوبة', 422);
}
if ($costPrice < 0) {
    fail('سعر التكلفة يجب أن يكون صفرًا أو أكثر', 422);
}
if ($sellingPrice < 0) {
    fail('سعر البيع يجب أن يكون صفرًا أو أكثر', 422);
}
if ($minStock < 0) {
    fail('الحد الأدنى للمخزون يجب أن يكون صفرًا أو أكثر', 422);
}

$costPrice    = round($costPrice, 2);
$sellingPrice = round($sellingPrice, 2);
$minStock     = round($minStock, 2);

$pdo = db();

try {
    $pdo->beginTransaction();

    /* 1) التأكّد من وجود المنتج (مع قفل الصف). */
    $exists = $pdo->prepare('SELECT ProductId FROM products WHERE ProductId = ? LIMIT 1 FOR UPDATE');
    $exists->execute([$productId]);
    if ($exists->fetchColumn() === false) {
        throw new RuntimeException('المنتج غير موجود', 404);
    }

    /* 2) التحقّق من تفرّد الرمز مع استثناء المنتج نفسه. */
    $check = $pdo->prepare('SELECT ProductId FROM products WHERE SKU = ? AND ProductId <> ? LIMIT 1');
    $check->execute([$sku, $productId]);
    if ($check->fetchColumn() !== false) {
        throw new RuntimeException('رمز المنتج (SKU) مستخدم مسبقًا لمنتج آخر', 422);
    }

    /* 3) تحديث الحقول. */
    $update = $pdo->prepare(
        'UPDATE products
         SET SKU = ?, ProductName = ?, CategoryId = ?, Unit = ?, CostPrice = ?,
             SellingPrice = ?, MinStockLevel = ?, Barcode = ?, UpdatedAt = NOW()
         WHERE ProductId = ?'
    );
    $update->execute([
        $sku,
        $productName,
        $categoryId,
        $unit,
        $costPrice,
        $sellingPrice,
        $minStock,
        $barcode !== '' ? $barcode : null,
        $productId,
    ]);

    $pdo->commit();
} catch (Throwable $e) {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }

    $code = (int) $e->getCode();
    if ($code < 400 || $code > 599) {
        error_log('products_update failed: ' . $e->getMessage());
        fail('تعذّر تحديث المنتج، حاول مرة أخرى', 500);
    }

    fail($e->getMessage(), $code);
}

ok([
    'productId' => $productId,
], 'تم تحديث المنتج بنجاح');
