<?php
declare(strict_types=1);

/**
 * POST /api/alerts/scan
 * الأدوار المسموحة: Owner, InventoryManager, Admin.
 * يفحص المنتجات الفعّالة التي بلغت الحد الأدنى وينشئ تنبيهًا لمن لا يملك
 * تنبيهًا غير مقروء، ضمن معاملة واحدة. يُعيد عدد التنبيهات المُنشأة.
 */

requireRole(['Owner', 'InventoryManager', 'Admin']);

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('طريقة الطلب غير صحيحة، المطلوب POST', 400);
}

$pdo = db();

try {
    $pdo->beginTransaction();

    $products = $pdo->query(
        'SELECT p.ProductId, p.ProductName, p.CurrentStock, p.MinStockLevel, p.Unit
         FROM products p
         WHERE p.IsActive = 1
           AND p.CurrentStock <= p.MinStockLevel
           AND NOT EXISTS (
               SELECT 1 FROM stockalerts a
               WHERE a.ProductId = p.ProductId
                 AND a.AlertType = \'LowStock\'
                 AND a.IsRead = 0
           )'
    )->fetchAll();

    $insertAlert = $pdo->prepare(
        'INSERT INTO stockalerts (ProductId, AlertType, Message, IsRead) VALUES (?, ?, ?, 0)'
    );

    $created = 0;
    foreach ($products as $product) {
        $message = 'المنتج "' . $product['ProductName'] . '" وصل إلى الحد الأدنى للمخزون (المتبقي: '
            . number_format((float) $product['CurrentStock'], 2, '.', '') . ' ' . $product['Unit'] . ')';

        $insertAlert->execute([(int) $product['ProductId'], 'LowStock', $message]);
        $created++;
    }

    $pdo->commit();
} catch (Throwable $e) {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }

    error_log('alerts_scan failed: ' . $e->getMessage());
    fail('تعذّر فحص المخزون، حاول مرة أخرى', 500);
}

ok([
    'created' => $created,
], 'تم فحص المخزون وإنشاء التنبيهات');
