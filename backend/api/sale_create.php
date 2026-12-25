<?php
declare(strict_types=1);

/**
 * POST /api/sale_create
 * الأدوار المسموحة: Owner, Cashier.
 * Body: { customerName?, paymentMethod, discount?, paidAmount, items:[{productId, quantity, unitPrice}] }
 * تُنفّذ كل الخطوات داخل معاملة واحدة (Transaction).
 */

requireRole(['Owner', 'Cashier']);

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('طريقة الطلب غير صحيحة، المطلوب POST', 400);
}

$body = request_body();

$userId        = (int) $_SESSION['user_id'];
$customerName  = body_str($body, 'customerName');
$paymentMethod = body_str($body, 'paymentMethod');
$discount      = body_num($body, 'discount', 0.0);
$paidAmount    = body_num($body, 'paidAmount', 0.0);
$items         = $body['items'] ?? null;

if ($paymentMethod === '') {
    $paymentMethod = SALE_PAYMENT_CASH;
}
if ($discount < 0) {
    fail('قيمة الخصم غير صحيحة', 422);
}
if ($paidAmount < 0) {
    fail('المبلغ المدفوع غير صحيح', 422);
}
if (!is_array($items) || count($items) === 0) {
    fail('يجب إضافة منتج واحد على الأقل', 422);
}

/* تنقية عناصر الفاتورة والتحقّق منها */
$cleanItems = [];
foreach ($items as $item) {
    if (!is_array($item)) {
        fail('صيغة عناصر الفاتورة غير صحيحة', 422);
    }

    $productId = (int) ($item['productId'] ?? 0);
    $quantity  = isset($item['quantity']) && is_numeric($item['quantity']) ? (float) $item['quantity'] : 0.0;
    $unitPrice = isset($item['unitPrice']) && is_numeric($item['unitPrice']) ? (float) $item['unitPrice'] : 0.0;

    if ($productId <= 0) {
        fail('معرّف منتج غير صالح في الفاتورة', 422);
    }
    if ($quantity <= 0) {
        fail('كمية المنتج يجب أن تكون أكبر من صفر', 422);
    }
    if ($unitPrice < 0) {
        fail('سعر البيع غير صالح', 422);
    }

    $cleanItems[] = [
        'productId' => $productId,
        'quantity'  => $quantity,
        'unitPrice' => $unitPrice,
    ];
}

$pdo = db();

try {
    $pdo->beginTransaction();

    /* 1) جلب المنتجات مع قفل الصفوف، وتجميع الكميات المطلوبة لكل منتج */
    $products = []; // ProductId => بيانات المنتج
    $needed   = []; // ProductId => إجمالي الكمية المطلوبة

    $selectProduct = $pdo->prepare(
        'SELECT ProductId, ProductName, Unit, CostPrice, CurrentStock, MinStockLevel
         FROM products WHERE ProductId = ? AND IsActive = 1 FOR UPDATE'
    );

    foreach ($cleanItems as $item) {
        $pid = $item['productId'];

        if (!isset($products[$pid])) {
            $selectProduct->execute([$pid]);
            $row = $selectProduct->fetch();
            if (!$row) {
                throw new RuntimeException('المنتج غير موجود أو غير مُفعّل (المعرّف: ' . $pid . ')', 422);
            }
            $products[$pid] = $row;
        }

        $needed[$pid] = ($needed[$pid] ?? 0.0) + $item['quantity'];
    }

    /* 2) التحقّق من توفّر المخزون */
    foreach ($needed as $pid => $qty) {
        if ($qty > (float) $products[$pid]['CurrentStock']) {
            throw new RuntimeException(
                'لا يوجد مخزون كافٍ للمنتج: ' . $products[$pid]['ProductName'],
                422
            );
        }
    }

    /* 3) حساب الإجماليات */
    $subTotal = 0.0;
    foreach ($cleanItems as $item) {
        $subTotal += $item['quantity'] * $item['unitPrice'];
    }

    $subTotal   = round($subTotal, 2);
    $discount   = round($discount, 2);
    $total      = round($subTotal - $discount, 2);
    if ($total < 0) {
        $total = 0.0;
    }
    $paidAmount = round($paidAmount, 2);
    $change     = $paidAmount - $total;
    if ($change < 0) {
        $change = 0.0;
    }

    /* 4) توليد رقم الفاتورة INV-YYYY-NNNN */
    $year   = date('Y');
    $prefix = 'INV-' . $year . '-';

    $selectInvoice = $pdo->prepare(
        'SELECT InvoiceNumber FROM sales WHERE InvoiceNumber LIKE ? ORDER BY InvoiceNumber DESC LIMIT 1'
    );
    $selectInvoice->execute([$prefix . '%']);
    $lastInvoice = $selectInvoice->fetchColumn();

    $sequence      = $lastInvoice === false ? 1 : ((int) substr((string) $lastInvoice, strlen($prefix)) + 1);
    $invoiceNumber = $prefix . str_pad((string) $sequence, 4, '0', STR_PAD_LEFT);

    /* 5) إدراج الفاتورة */
    $insertSale = $pdo->prepare(
        'INSERT INTO sales
            (InvoiceNumber, UserId, CustomerName, SaleDate, SubTotal, DiscountAmount, TaxAmount,
             TotalAmount, PaidAmount, ChangeAmount, PaymentMethod, Status)
         VALUES (?, ?, ?, NOW(), ?, ?, 0, ?, ?, ?, ?, ?)'
    );
    $insertSale->execute([
        $invoiceNumber,
        $userId,
        $customerName !== '' ? $customerName : null,
        $subTotal,
        $discount,
        $total,
        $paidAmount,
        $change,
        $paymentMethod,
        SALE_STATUS_COMPLETED,
    ]);

    $saleId = (int) $pdo->lastInsertId();

    /* 6) إدراج العناصر + خصم المخزون + تسجيل حركات المخزون */
    $insertItem = $pdo->prepare(
        'INSERT INTO saleitems (SaleId, ProductId, Quantity, UnitPrice, CostPrice, Discount)
         VALUES (?, ?, ?, ?, ?, 0)'
    );
    $updateStock = $pdo->prepare(
        'UPDATE products SET CurrentStock = CurrentStock - ?, UpdatedAt = NOW() WHERE ProductId = ?'
    );
    $insertMovement = $pdo->prepare(
        'INSERT INTO inventorymovements
            (ProductId, MovementType, Quantity, ReferenceType, ReferenceId, Notes, UserId, MovementDate)
         VALUES (?, ?, ?, ?, ?, ?, ?, NOW())'
    );

    foreach ($cleanItems as $item) {
        $pid  = $item['productId'];
        $cost = (float) $products[$pid]['CostPrice'];

        $insertItem->execute([
            $saleId,
            $pid,
            $item['quantity'],
            $item['unitPrice'],
            $cost,
        ]);

        $updateStock->execute([$item['quantity'], $pid]);

        $insertMovement->execute([
            $pid,
            'OUT',
            $item['quantity'],
            'Sale',
            $saleId,
            'بيع - فاتورة ' . $invoiceNumber,
            $userId,
        ]);
    }

    /* 7) تنبيهات المخزون المنخفض (مرة واحدة لكل منتج بعد خصم إجمالي الكمية) */
    $insertAlert    = $pdo->prepare(
        'INSERT INTO stockalerts (ProductId, AlertType, Message, IsRead) VALUES (?, ?, ?, 0)'
    );
    $lowStockAlerts = [];

    foreach ($needed as $pid => $qty) {
        $newStock = (float) $products[$pid]['CurrentStock'] - $qty;
        $minStock = (float) $products[$pid]['MinStockLevel'];

        if ($newStock <= $minStock) {
            $message = 'المنتج "' . $products[$pid]['ProductName'] . '" وصل إلى الحد الأدنى للمخزون (المتبقي: '
                . number_format($newStock, 2, '.', '') . ' ' . $products[$pid]['Unit'] . ')';

            $insertAlert->execute([$pid, 'LowStock', $message]);

            $lowStockAlerts[] = [
                'productId'    => $pid,
                'productName'  => $products[$pid]['ProductName'],
                'currentStock' => round($newStock, 2),
                'minStock'     => round($minStock, 2),
                'unit'         => $products[$pid]['Unit'],
            ];
        }
    }

    $pdo->commit();
} catch (Throwable $e) {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }

    $code = (int) $e->getCode();
    if ($code < 400 || $code > 599) {
        error_log('sale_create failed: ' . $e->getMessage());
        fail('تعذّر إتمام عملية البيع، حاول مرة أخرى', 500);
    }

    fail($e->getMessage(), $code);
}

ok([
    'saleId'         => $saleId,
    'invoiceNumber'  => $invoiceNumber,
    'total'          => $total,
    'change'         => $change,
    'lowStockAlerts' => $lowStockAlerts,
], 'تم حفظ عملية البيع بنجاح', 201);
