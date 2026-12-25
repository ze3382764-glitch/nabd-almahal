<?php
declare(strict_types=1);

/**
 * POST /api/products
 * الأدوار المسموحة: Owner, InventoryManager.
 * Body: { sku, productName, categoryId?, unit, costPrice, sellingPrice, currentStock, minStockLevel, barcode? }
 * تُنفّذ الكتابة داخل معاملة واحدة، مع تسجيل حركة مخزون «رصيد افتتاحي» عند وجود كمية.
 */

requireRole(['Owner', 'InventoryManager']);

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('طريقة الطلب غير صحيحة، المطلوب POST', 400);
}

$body = request_body();

$sku          = body_str($body, 'sku');
$productName  = body_str($body, 'productName');
$unit         = body_str($body, 'unit');
$barcode      = body_str($body, 'barcode');
$costPrice    = body_num($body, 'costPrice', 0.0);
$sellingPrice = body_num($body, 'sellingPrice', 0.0);
$currentStock = body_num($body, 'currentStock', 0.0);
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
if ($currentStock < 0) {
    fail('الكمية الحالية يجب أن تكون صفرًا أو أكثر', 422);
}
if ($minStock < 0) {
    fail('الحد الأدنى للمخزون يجب أن يكون صفرًا أو أكثر', 422);
}

$costPrice    = round($costPrice, 2);
$sellingPrice = round($sellingPrice, 2);
$currentStock = round($currentStock, 2);
$minStock     = round($minStock, 2);
$userId       = (int) $_SESSION['user_id'];

$pdo = db();

try {
    $pdo->beginTransaction();

    /* 1) التحقّق من تفرّد الرمز (SKU). */
    $check = $pdo->prepare('SELECT ProductId FROM products WHERE SKU = ? LIMIT 1');
    $check->execute([$sku]);
    if ($check->fetchColumn() !== false) {
        throw new RuntimeException('رمز المنتج (SKU) مستخدم مسبقًا لمنتج آخر', 422);
    }

    /* 2) إدراج المنتج. */
    $insert = $pdo->prepare(
        'INSERT INTO products
            (SKU, ProductName, CategoryId, Unit, CostPrice, SellingPrice, CurrentStock, MinStockLevel, Barcode, IsActive)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 1)'
    );
    $insert->execute([
        $sku,
        $productName,
        $categoryId,
        $unit,
        $costPrice,
        $sellingPrice,
        $currentStock,
        $minStock,
        $barcode !== '' ? $barcode : null,
    ]);

    $productId = (int) $pdo->lastInsertId();

    /* 3) تسجيل حركة مخزون «رصيد افتتاحي» عند وجود كمية ابتدائية. */
    if ($currentStock > 0) {
        $movement = $pdo->prepare(
            'INSERT INTO inventorymovements
                (ProductId, MovementType, Quantity, ReferenceType, ReferenceId, Notes, UserId, MovementDate)
             VALUES (?, ?, ?, ?, ?, ?, ?, NOW())'
        );
        $movement->execute([
            $productId,
            'IN',
            $currentStock,
            'Initial',
            $productId,
            'رصيد افتتاحي عند إنشاء المنتج',
            $userId,
        ]);
    }

    $pdo->commit();
} catch (Throwable $e) {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }

    $code = (int) $e->getCode();
    if ($code < 400 || $code > 599) {
        error_log('products_create failed: ' . $e->getMessage());
        fail('تعذّر إنشاء المنتج، حاول مرة أخرى', 500);
    }

    fail($e->getMessage(), $code);
}

ok([
    'productId'   => $productId,
    'productName' => $productName,
    'sku'         => $sku,
], 'تم إنشاء المنتج بنجاح', 201);
