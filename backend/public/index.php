<?php
declare(strict_types=1);

/**
 * نقطة الدخول الوحيدة (Front Controller) لواجهة "نبض المحل".
 *
 * تُطابق المسار الواقع بعد /api/ مع جدول توجيه يدعم المقاطع الديناميكية
 * (مثل products/{id}/adjust_stock) وطريقة الطلب (GET/POST/PUT/DELETE)،
 * ثم تُنفّذ ملف الـ endpoint المناظر داخل مجلد api/.
 */

require_once __DIR__ . '/../config.php';
require_once __DIR__ . '/../core/response.php';
require_once __DIR__ . '/../core/session.php';
require_once __DIR__ . '/../core/db.php';
require_once __DIR__ . '/../core/auth.php';

// بدء جلسة PHP الأصلية لكل الطلبات.
start_session();

// مقاطع المسار الديناميكية الملتقطة (اسم المقطع => القيمة).
$GLOBALS['__route_params'] = [];

/**
 * إرجاع قيمة مقطع ديناميكي من المسار (مثل {id}).
 */
function route_param(string $name, ?string $default = null): ?string
{
    $params = $GLOBALS['__route_params'] ?? [];

    return isset($params[$name]) ? (string) $params[$name] : $default;
}

/**
 * جدول التوجيه: نمط المسار (تعبير نمطي) => [ طريقة الطلب => ملف التنفيذ ].
 * تُطابق الأنماط بالكامل (^…$) ويُختار أول نمط مطابق ثم الطريقة داخله.
 */
$routes = [
    'signup' => ['POST' => 'signup.php'],
    'login'  => ['POST' => 'login.php'],
    'logout' => ['POST' => 'logout.php'],

    'categories' => ['GET' => 'categories_list.php'],

    'products' => [
        'GET'  => 'products.php',
        'POST' => 'products_create.php',
    ],
    'products/(?P<id>\d+)' => [
        'PUT'    => 'products_update.php',
        'DELETE' => 'products_delete.php',
    ],
    'products/(?P<id>\d+)/adjust_stock' => ['POST' => 'product_adjust_stock.php'],
    'products/(?P<id>\d+)/movements'    => ['GET'  => 'product_movements.php'],

    'sale_create' => ['POST' => 'sale_create.php'],
    'sales_list'  => ['GET'  => 'sales_list.php'],
    'dashboard'   => ['GET'  => 'dashboard.php'],

    'expenses_save' => ['POST' => 'expenses_save.php'],
    'expenses'      => ['GET'  => 'expenses_list.php'],

    'reports/net_profit'   => ['GET' => 'reports_net_profit.php'],
    'reports/sales_by_day' => ['GET' => 'reports_sales_by_day.php'],
    'reports/top_products' => ['GET' => 'reports_top_products.php'],
    'reports/summary'      => ['GET' => 'reports_summary.php'],

    'alerts'                  => ['GET'  => 'alerts_list.php'],
    'alerts/scan'             => ['POST' => 'alerts_scan.php'],
    'alerts/count'            => ['GET'  => 'alerts_count.php'],
    'alerts/(?P<id>\d+)/read' => ['POST' => 'alerts_read.php'],

    // إدارة المستخدمين (UC-09): المسارات الحرفية قبل الديناميكية.
    'users'                         => [
        'GET'  => 'users_list.php',
        'POST' => 'users_create.php',
    ],
    'users/roles'                   => ['GET'    => 'users_roles.php'],
    'users/(?P<id>\d+)'             => [
        'GET'    => 'users_show.php',
        'PUT'    => 'users_update.php',
        'DELETE' => 'users_delete.php',
    ],
    'users/(?P<id>\d+)/activate'        => ['POST' => 'users_activate.php'],
    'users/(?P<id>\d+)/reset_password'  => ['POST' => 'users_reset_password.php'],
];

$method = strtoupper((string) ($_SERVER['REQUEST_METHOD'] ?? 'GET'));

// استخراج المسار الموجود بعد /api/ من رابط الطلب.
$path   = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH);
$path   = is_string($path) ? rawurldecode($path) : '';
$marker = strpos($path, '/api/');
$route  = $marker === false ? '' : trim(substr($path, $marker + 5), '/');

try {
    if ($route === '') {
        fail('المسار المطلوب غير موجود', 404);
    }

    $matchedFile  = null;
    $methodExists = false;

    foreach ($routes as $pattern => $handlers) {
        if (preg_match('#^' . $pattern . '$#', $route, $matches) !== 1) {
            continue;
        }

        // المسار مطابق؛ نتحقّق من طريقة الطلب.
        if (!isset($handlers[$method])) {
            $methodExists = true;
            continue;
        }

        // استخراج المقاطع الديناميكية المسماة (id وغيرها).
        $params = [];
        foreach ($matches as $key => $value) {
            if (!is_int($key)) {
                $params[$key] = (string) $value;
            }
        }
        $GLOBALS['__route_params'] = $params;

        $matchedFile = $handlers[$method];
        break;
    }

    if ($matchedFile === null) {
        if ($methodExists) {
            fail('طريقة الطلب غير صحيحة', 400);
        }
        fail('المسار المطلوب غير موجود', 404);
    }

    require __DIR__ . '/../api/' . $matchedFile;
} catch (Throwable $e) {
    error_log('Unhandled error: ' . $e->getMessage());
    fail('حدث خطأ غير متوقع في الخادم', 500);
}
