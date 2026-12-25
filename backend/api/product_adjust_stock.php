<?php
declare(strict_types=1);

/**
 * POST /api/products/{id}/adjust_stock
 * الأدوار المسموحة: Owner, InventoryManager.
 * Body: { movementType: 'IN'|'OUT'|'ADJUST', quantity: number, notes? }
 * تُنفّذ كل الخطوات داخل معاملة واحدة، وتُنشئ تنبيه نقص عند بلوغ الحد الأدنى.
 */

requireRole(['Owner', 'InventoryManager']);

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('طريقة الطلب غير صحيحة، المطلوب POST', 400);
}

$productId = (int) route_param('id', '0');
if ($productId <= 0) {
    fail('معرّف المنتج غير صالح', 422);
}

$body = request_body();

$movementType = strtoupper(body_str($body, 'movementType'));
$quantity     = body_num($body, 'quantity', 0.0);
$notes        = body_str($body, 'notes');
$userId       = (int) $_SESSION['user_id'];

if (!in_array($movementType, ['IN', 'OUT', 'ADJUST'], true)) {
    fail('نوع الحركة غير صالح، يجب أن يكون IN أو OUT أو ADJUST', 422);
}
if ($quantity <= 0) {
    fail('الكمية يجب أن تكون أكبر من صفر', 422);
}

$quantity = round($quantity, 2);

$pdo = db();

try {
    $pdo->beginTransaction();

    /* 1) جلب المنتج مع قفل الصف. */
    $select = $pdo->prepare(
        'SELECT ProductId, ProductName, Unit, CurrentStock, MinStockLevel
         FROM products WHERE ProductId = ? AND IsActive = 1 FOR UPDATE'
    );
    $select->execute([$productId]);
    $product = $select->fetch();

    if (!$product) {
        throw new RuntimeException('المنتج غير موجود', 404);
    }

    $currentStock = (float) $product['CurrentStock'];
    $minStock     = (float) $product['MinStockLevel'];

    /* 2) حساب الكمية الجديدة حسب نوع الحركة. */
    switch ($movementType) {
        case 'IN':
            $newStock = $currentStock + $quantity;
            break;
        case 'OUT':
            if ($currentStock < $quantity) {
                throw new RuntimeException('الكمية غير كافية في المخزون', 422);
            }
            $newStock = $currentStock - $quantity;
            break;
        default: // ADJUST: جرد مطلق.
            $newStock = $quantity;
            break;
    }

    if ($newStock < 0) {
        $newStock = 0.0;
    }
    $newStock = round($newStock, 2);

    /* 3) تحديث الكمية. */
    $update = $pdo->prepare('UPDATE products SET CurrentStock = ?, UpdatedAt = NOW() WHERE ProductId = ?');
    $update->execute([$newStock, $productId]);

    /* 4) تسجيل حركة المخزون. */
    $movement = $pdo->prepare(
        'INSERT INTO inventorymovements
            (ProductId, MovementType, Quantity, ReferenceType, ReferenceId, Notes, UserId, MovementDate)
         VALUES (?, ?, ?, ?, ?, ?, ?, NOW())'
    );
    $movement->execute([
        $productId,
        $movementType,
        $quantity,
        'Adjustment',
        $productId,
        $notes !== '' ? $notes : null,
        $userId,
    ]);

    /* 5) تنبيه نقص المخزون عند بلوغ الحد الأدنى. */
    $alertCreated = false;
    if ($newStock <= $minStock) {
        $message = 'المنتج "' . $product['ProductName'] . '" وصل إلى الحد الأدنى للمخزون (المتبقي: '
            . number_format($newStock, 2, '.', '') . ' ' . $product['Unit'] . ')';

        $insertAlert = $pdo->prepare(
            'INSERT INTO stockalerts (ProductId, AlertType, Message, IsRead) VALUES (?, ?, ?, 0)'
        );
        $insertAlert->execute([$productId, 'LowStock', $message]);
        $alertCreated = true;
    }

    $pdo->commit();
} catch (Throwable $e) {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }

    $code = (int) $e->getCode();
    if ($code < 400 || $code > 599) {
        error_log('product_adjust_stock failed: ' . $e->getMessage());
        fail('تعذّر تعديل المخزون، حاول مرة أخرى', 500);
    }

    fail($e->getMessage(), $code);
}

ok([
    'productId'    => $productId,
    'newStock'     => $newStock,
    'alertCreated' => $alertCreated,
], 'تم تعديل المخزون بنجاح');
