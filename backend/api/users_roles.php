<?php
declare(strict_types=1);

/**
 * GET /api/users/roles
 * جلب قائمة الأدوار المتاحة. متاح لدورَي Owner و Admin.
 */

requireRole(['Owner', 'Admin']);

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    fail('طريقة الطلب غير صحيحة، المطلوب GET', 400);
}

$stmt = db()->query('SELECT RoleId, RoleName FROM roles ORDER BY RoleId ASC');
$rows = $stmt->fetchAll();

$roles = array_map(static function (array $row): array {
    return [
        'roleId'   => (int) $row['RoleId'],
        'roleName' => (string) $row['RoleName'],
    ];
}, $rows);

ok($roles, 'تم جلب الأدوار بنجاح');
