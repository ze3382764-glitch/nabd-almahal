<?php
declare(strict_types=1);

/**
 * إعدادات تطبيق "نبض المحل" الأساسية.
 * لا يعتمد على أي مكتبات خارجية أو Composer.
 */

/* ---------------- قاعدة البيانات (MySQL/MariaDB عبر PDO) ---------------- */
/* ---------------- قاعدة البيانات (MySQL/MariaDB عبر PDO) ---------------- */
define('DB_HOST', getenv('DB_HOST') ?: '127.0.0.1');
define('DB_PORT', '3306');
define('DB_NAME', getenv('DB_NAME') ?: 'nabd_amhl');
define('DB_USER', getenv('DB_USER') ?: 'root');
define('DB_PASS', getenv('DB_PASS') ?: '');
define('DB_CHARSET', 'utf8mb4');

/* ---------------- الجلسة (مصادقة PHP الأصلية فقط) ---------------- */
define('SESSION_NAME', 'PHPSESSID');
define('SESSION_LIFETIME', 60 * 60 * 24 * 7); // أسبوع واحد بالثواني

/* ---------------- ثوابت العمل ---------------- */
define('SALE_STATUS_COMPLETED', 'مكتملة');
define('SALE_PAYMENT_CASH', 'نقدي');
define('ALLOWED_ROLES', ['Owner', 'Cashier', 'InventoryManager']);

/* ---------------- المنطقة الزمنية والأخطاء ---------------- */
date_default_timezone_set('Africa/Tripoli');

// لا نُخرج أخطاء HTML تُفسد استجابة JSON، بل نسجّلها فقط.
ini_set('display_errors', '0');
ini_set('log_errors', '1');
error_reporting(E_ALL);
