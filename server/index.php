<?php
declare(strict_types=1);
require __DIR__ . '/app/core.php';
foreach (['classify', 'normalize', 'sample', 'sync', 'api', 'admin'] as $f) require __DIR__ . "/app/$f.php";
set_exception_handler(function (Throwable $x) { error_log((string)$x); http_response_code(500); if (str_contains($_SERVER['REQUEST_URI'] ?? '', '/api/')) { header('Content-Type: application/json'); echo '{"error":"server"}'; } else echo 'Server mein masla aa gaya. Tafseel storage/error.log mein hai.'; });
$base = rtrim(str_replace('\\', '/', dirname($_SERVER['SCRIPT_NAME'])), '/'); define('BASE', $base);
$path = rawurldecode((string)parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH)); if ($base !== '' && str_starts_with($path, $base)) $path = substr($path, strlen($base));
$path = '/' . trim($path, '/');
if (str_starts_with($path, '/api/')) api(substr($path, 5));
admin($path);
