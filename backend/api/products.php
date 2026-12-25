<?php
declare(strict_types=1);

/**
 * GET /api/products?search=&lowStock=1
 * جلب المنتجات الفعّالة مع اسم التصنيف. يتطلّب تسجيل الدخول.
 */

requireLogin();

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    fail('طريقة الطلب غير صحيحة، المطلوب GET', 400);
}

$search   = isset($_GET['search']) ? trim((string) $_GET['search']) : '';
$lowStock = !empty($_GET['lowStock']);

$sql = 'SELECT p.ProductId, p.SKU, p.ProductName, p.CategoryId, c.CategoryName,
               p.Unit, p.CostPrice, p.SellingPrice, p.CurrentStock, p.MinStockLevel
        FROM products p
        LEFT JOIN categories c ON c.CategoryId = p.CategoryId
        WHERE p.IsActive = 1';
$params = [];

if ($search !== '') {
    $sql .= ' AND (p.ProductName LIKE :s1 OR p.SKU LIKE :s2 OR p.Barcode LIKE :s3)';
    $like = '%' . $search . '%';
    $params[':s1'] = $like;
    $params[':s2'] = $like;
    $params[':s3'] = $like;
}

if ($lowStock) {
    $sql .= ' AND p.CurrentStock <= p.MinStockLevel';
}

$sql .= ' ORDER BY p.ProductName ASC';

$stmt = db()->prepare($sql);
$stmt->execute($params);
$rows = $stmt->fetchAll();

$products = array_map(static function (array $row): array {
    return [
        'productId'    => (int) $row['ProductId'],
        'sku'          => (string) $row['SKU'],
        'productName'  => (string) $row['ProductName'],
        'categoryId'   => $row['CategoryId'] === null ? null : (int) $row['CategoryId'],
        'categoryName' => $row['CategoryName'] === null ? null : (string) $row['CategoryName'],
        'unit'         => (string) $row['Unit'],
        'costPrice'    => (float) $row['CostPrice'],
        'sellingPrice' => (float) $row['SellingPrice'],
        'currentStock' => (float) $row['CurrentStock'],
        'minStock'     => (float) $row['MinStockLevel'],
    ];
}, $rows);

ok($products, 'تم جلب المنتجات بنجاح');
