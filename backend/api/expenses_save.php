<?php
declare(strict_types=1);

/**
 * POST /api/expenses_save
 * الدور المسموح: Owner.
 * Body: { expenseDate, category, amount, description? }
 */

requireRole(['Owner']);

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('طريقة الطلب غير صحيحة، المطلوب POST', 400);
}

$body = request_body();

$expenseDate = body_str($body, 'expenseDate');
$category    = body_str($body, 'category');
$amount      = body_num($body, 'amount', 0.0);
$description = body_str($body, 'description');
$userId      = (int) $_SESSION['user_id'];

if ($expenseDate === '' || !valid_date($expenseDate)) {
    fail('تاريخ المصروف غير صالح', 422);
}
if ($category === '') {
    fail('تصنيف المصروف مطلوب', 422);
}
if ($amount <= 0) {
    fail('قيمة المصروف يجب أن تكون أكبر من صفر', 422);
}

$amount = round($amount, 2);

$stmt = db()->prepare(
    'INSERT INTO expenses (ExpenseDate, Category, Amount, Description, UserId)
     VALUES (?, ?, ?, ?, ?)'
);
$stmt->execute([
    $expenseDate,
    $category,
    $amount,
    $description !== '' ? $description : null,
    $userId,
]);

$expenseId = (int) db()->lastInsertId();

ok([
    'expenseId'   => $expenseId,
    'expenseDate' => $expenseDate,
    'category'    => $category,
    'amount'      => $amount,
    'description' => $description !== '' ? $description : null,
], 'تم حفظ المصروف بنجاح', 201);
