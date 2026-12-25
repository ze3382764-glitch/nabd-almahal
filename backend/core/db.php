<?php
declare(strict_types=1);

/**
 * اتصال قاعدة البيانات عبر PDO (MySQL/MariaDB) + دوال مساعدة للأدوار.
 */

/** إرجاع اتصال PDO وحيد (Singleton). */
function db(): PDO
{
    static $pdo = null;

    if ($pdo instanceof PDO) {
        return $pdo;
    }

    $dsn = 'mysql:host=' . DB_HOST . ';port=' . DB_PORT . ';dbname=' . DB_NAME . ';charset=' . DB_CHARSET;

    try {
        $pdo = new PDO($dsn, DB_USER, DB_PASS, [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES   => false,
        ]);
    } catch (PDOException $e) {
        error_log('DB connection failed: ' . $e->getMessage());
        json_response(null, 500, 'تعذّر الاتصال بقاعدة البيانات');
    }

    return $pdo;
}

/** إرجاع اسم الدور من معرّفه. */
function roleNameById(int $roleId): ?string
{
    $stmt = db()->prepare('SELECT RoleName FROM roles WHERE RoleId = ? LIMIT 1');
    $stmt->execute([$roleId]);
    $name = $stmt->fetchColumn();

    return $name === false ? null : (string) $name;
}

/** إرجاع معرّف الدور من اسمه. */
function roleIdByName(string $roleName): ?int
{
    $stmt = db()->prepare('SELECT RoleId FROM roles WHERE RoleName = ? LIMIT 1');
    $stmt->execute([$roleName]);
    $id = $stmt->fetchColumn();

    return $id === false ? null : (int) $id;
}
