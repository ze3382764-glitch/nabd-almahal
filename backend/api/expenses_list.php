<?php
declare(strict_types=1);

/**
 * GET /api/expenses?from=&to=&limit=100
 * الأدوار المسموحة: Owner, Admin.
 * جلب المصروفات ضمن نطاق زمني مع اسم المستخدم المُدخل.
 */

requireRole(['Owner', 'Admin']);

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    fail('طريقة الطلب غير صحيحة، المطلوب GET', 400);
}

$from  = isset($_GET['from']) ? trim((string) $_GET['from']) : '';
$to    = isset($_GET['to']) ? trim((string) $_GET['to']) : '';
$limit = isset($_GET['limit']) && is_numeric($_GET['limit']) ? (int) $_GET['limit'] : 100;

if ($limit <= 0) {
    $limit = 100;
}
if ($limit > 500) {
    $limit = 500;
}

$sql = 'SELECT e.ExpenseId, e.ExpenseDate, e.Category, e.Amount, e.Description,
               u.FullName AS UserName
        FROM expenses e
        LEFT JOIN users u ON u.UserId = e.UserId
        WHERE 1 = 1';
$params = [];

if ($from !== '') {
    if (!valid_date($from)) {
        fail('تاريخ البداية غير صالح', 422);
    }
    $sql .= ' AND e.ExpenseDate >= ?';
    $params[] = $from;
}

if ($to !== '') {
    if (!valid_date($to)) {
        fail('تاريخ النهاية غير صالح', 422);
    }
    $sql .= ' AND e.ExpenseDate <= ?';
    $params[] = $to;
}

$sql .= ' ORDER BY e.ExpenseDate DESC, e.ExpenseId DESC LIMIT ' . $limit;

$stmt = db()->prepare($sql);
$stmt->execute($params);
$rows = $stmt->fetchAll();

$expenses = array_map(static function (array $row): array {
    return [
        'expenseId'   => (int) $row['ExpenseId'],
        'expenseDate' => (string) $row['ExpenseDate'],
        'category'    => (string) $row['Category'],
        'amount'      => (float) $row['Amount'],
        'description' => $row['Description'] === null ? null : (string) $row['Description'],
        'userName'    => $row['UserName'] === null ? null : (string) $row['UserName'],
    ];
}, $rows);

ok($expenses, 'تم جلب المصروفات بنجاح');
