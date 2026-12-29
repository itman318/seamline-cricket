<?php $p = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH); if (preg_match('~^/(app|storage)(/|$)~', $p)) { http_response_code(403); exit; }
if ($p !== '/' && is_file($_SERVER['DOCUMENT_ROOT'] . $p) && !str_ends_with($p, '.php')) return false; $_SERVER['SCRIPT_NAME'] = '/index.php'; require $_SERVER['DOCUMENT_ROOT'] . '/index.php';
