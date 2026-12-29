<?php
declare(strict_types=1);
if (PHP_SAPI !== 'cli' && PHP_SAPI !== 'cgi-fcgi' || isset($_SERVER['REQUEST_METHOD'])) { http_response_code(404); exit; }
require __DIR__ . '/app/core.php'; foreach (['classify', 'normalize', 'sample', 'sync'] as $f) require __DIR__ . "/app/$f.php";
if (!cfg()) exit("Pehle website khol kar install karein.\n");
@set_time_limit(70); $end = time() + 54;
do { sync_due(); $wait = min(live_gap(), 15); if (time() + $wait >= $end) break; sleep(max(3, $wait)); setting('mode', true); } while (time() < $end);
