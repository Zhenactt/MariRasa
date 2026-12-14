<?php

declare(strict_types=1);

/**
 * Wasmer PHP built-in server front-controller router for Laravel.
 *
 * Passes existing public static files directly to PHP's built-in server and
 * delegates all dynamic/dot-containing paths (such as Livewire assets) as well
 * as /storage/... requests to public/index.php (which invokes bootstrap/wasmer.php).
 */

$appRoot = dirname(__DIR__);
$publicPath = $appRoot . '/public';

$uri = rawurldecode(parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/');
$publicReal = realpath($publicPath);
$requested = realpath($publicPath . $uri);

if (
    $uri !== '/'
    && $publicReal !== false
    && $requested !== false
    && str_starts_with($requested, $publicReal . DIRECTORY_SEPARATOR)
    && is_file($requested)
) {
    return false;
}

$_SERVER['SCRIPT_FILENAME'] = $publicPath . '/index.php';
$_SERVER['SCRIPT_NAME'] = '/index.php';

chdir($publicPath);

require $publicPath . '/index.php';
