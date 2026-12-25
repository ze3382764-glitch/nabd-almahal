<?php
declare(strict_types=1);

/**
 * GET /api/users?role=&isActive=&search=&limit=100
 * جلب المستخدمين مع أسمائهم وأدوارهم. متاح لدورَي Owner و Admin.
 */

requireRole(['Owner', 'Admin']);

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    fail('طريقة الطلب غير صحيحة، المطلوب GET', 400);
}

/**
 * تحويل صف قاعدة البيانات إلى كائن مستخدم موحّد.
 */
function user_row_to_array(array $row): array
{
    return [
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
    ];
}

$role     = isset($_GET['role']) ? trim((string) $_GET['role']) : '';
$isActive = isset($_GET['isActive']) ? trim((string) $_GET['isActive']) : '';
$search   = isset($_GET['search']) ? trim((string) $_GET['search']) : '';
$limit    = isset($_GET['limit']) ? (int) $_GET['limit'] : 100;

if ($limit < 1 || $limit > 500) {
    $limit = 100;
}

$sql = 'SELECT u.UserId, u.FullName, u.UserName, u.Email, u.Phone, u.ShopName,
               u.RoleId, r.RoleName, u.IsActive, u.LastLoginAt, u.CreatedAt
        FROM users u
        LEFT JOIN roles r ON r.RoleId = u.RoleId
        WHERE 1 = 1';
$params = [];

if ($role !== '') {
    $sql .= ' AND r.RoleName = :role';
    $params[':role'] = $role;
}

if ($isActive === '0' || $isActive === '1') {
    $sql .= ' AND u.IsActive = :active';
    $params[':active'] = (int) $isActive;
}

if ($search !== '') {
    $sql .= ' AND (u.FullName LIKE :s1 OR u.UserName LIKE :s2 OR u.Email LIKE :s3)';
    $like = '%' . $search . '%';
    $params[':s1'] = $like;
    $params[':s2'] = $like;
    $params[':s3'] = $like;
}

// $limit مُتحقَّق منه كعدد صحيح أعلاه، فإدراجه المباشر آمن.
$sql .= ' ORDER BY u.CreatedAt DESC, u.UserId DESC LIMIT ' . $limit;

$stmt = db()->prepare($sql);
$stmt->execute($params);

$users = array_map('user_row_to_array', $stmt->fetchAll());

ok($users, 'تم جلب المستخدمين بنجاح');
