<?php
declare(strict_types=1);

/**
 * GET /api/users/{id}
 * جلب بيانات مستخدم واحد. متاح لدورَي Owner و Admin.
 */

requireRole(['Owner', 'Admin']);

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    fail('طريقة الطلب غير صحيحة، المطلوب GET', 400);
}

$id = (int) route_param('id', '0');

$stmt = db()->prepare(
    'SELECT u.UserId, u.FullName, u.UserName, u.Email, u.Phone, u.ShopName,
            u.RoleId, r.RoleName, u.IsActive, u.LastLoginAt, u.CreatedAt
     FROM users u
     LEFT JOIN roles r ON r.RoleId = u.RoleId
     WHERE u.UserId = ? LIMIT 1'
);
$stmt->execute([$id]);
$row = $stmt->fetch();

if (!$row) {
    fail('المستخدم غير موجود', 404);
}

ok([
    'userId'      => (int) $row['UserId'],
    'fullName'    => (string) ($row['FullName'] ?? ''),
    'userName'    => (string) ($row['UserName'] ?? ''),
    'email'       => $row['Email'] === null ? '' : (string) $row['Email'],
    'phone'       => $row['Phone'] === null ? '' : (string) $row['Phone'],
    'shopName'    => $row['ShopName'] === null ? '' : (string) $row['ShopName'],
    'roleId'      => $row['RoleId'] === null ? 0 : (int) $row['RoleId'],
    'roleName'    => $row['RoleName'] === null ? '' : (string) $row['RoleName'],
    'isActive'    => (int) ($row['IsActive'] ?? 0) === 1,
    'lastLoginAt' => $row['LastLoginAt'],
    'createdAt'   => $row['CreatedAt'],
], 'تم جلب بيانات المستخدم بنجاح');
