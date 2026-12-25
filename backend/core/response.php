<?php
declare(strict_types=1);

/**
 * أدوات الاستجابة JSON الموحّدة (UTF-8).
 * الصيغة: { "success": bool, "data": ..., "message": "نص عربي" }
 */

/**
 * إرسال استجابة JSON ثم إنهاء الطلب.
 */
function json_response($data, int $status, string $message): void
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');

    echo json_encode([
        'success' => $status >= 200 && $status < 300,
        'data'    => $data,
        'message' => $message,
    ], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);

    exit;
}

/** استجابة نجاح. */
function ok($data = null, string $message = 'تمت العملية بنجاح', int $status = 200): void
{
    json_response($data, $status, $message);
}

/** استجابة خطأ. */
function fail(string $message, int $status = 400, $data = null): void
{
    json_response($data, $status, $message);
}

/** قراءة جسم الطلب كـ JSON وإرجاع مصفوفة ترابطية. */
function request_body(): array
{
    $raw = file_get_contents('php://input');

    if ($raw === false || trim($raw) === '') {
        return [];
    }

    $decoded = json_decode($raw, true);

    if (!is_array($decoded)) {
        fail('صيغة الطلب غير صحيحة (JSON غير صالح)', 400);
    }

    return $decoded;
}

/** قراءة قيمة نصية نظيفة من المصفوفة. */
function body_str(array $body, string $key): string
{
    if (!isset($body[$key]) || is_array($body[$key])) {
        return '';
    }

    return trim((string) $body[$key]);
}

/** قراءة قيمة رقمية من المصفوفة. */
function body_num(array $body, string $key, float $default = 0.0): float
{
    if (!isset($body[$key]) || !is_numeric($body[$key])) {
        return $default;
    }

    return (float) $body[$key];
}

/** التحقّق من أن النص تاريخ بصيغة YYYY-MM-DD صحيحة. */
function valid_date(string $value): bool
{
    $date = DateTime::createFromFormat('Y-m-d', $value);

    return $date !== false && $date->format('Y-m-d') === $value;
}
