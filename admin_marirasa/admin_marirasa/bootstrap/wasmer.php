<?php

declare(strict_types=1);

use Illuminate\Foundation\Application;

/**
 * Bootstrap Wasmer runtime environment, writable storage, and MySQL database config.
 */
function wasmerBootstrapRuntime(Application $app): void
{
    wasmerLoadAppYamlEnvIfNeeded($app->basePath());

    $isTesting = PHP_SAPI === 'cli' && wasmerGetEnv('APP_ENV') === 'testing';
    if (! $isTesting && wasmerTryFastBootstrapFromMarker($app)) {
        wasmerConfigureMysqlRuntime($app);

        return;
    }

    $activeStorage = wasmerEnsureWritableStorage($app);
    wasmerConfigureMysqlRuntime($app);

    if (! $isTesting) {
        $markerPayload = json_encode([
            'storage' => $activeStorage,
            'target' => wasmerGetEnv('DB_DATABASE') ?? wasmerGetEnv('DB_NAME') ?? '',
        ]);

        if (is_string($markerPayload)) {
            @file_put_contents(wasmerMarkerPath($app->basePath()), $markerPayload);
        }
    }
}

/**
 * Return the per-container /tmp readiness marker path for this base directory.
 */
function wasmerMarkerPath(string $basePath): string
{
    return rtrim(sys_get_temp_dir(), '/\\') . '/.wasmer-marirasa-ready-' . substr(md5($basePath), 0, 12) . '.json';
}

/**
 * Fast-path warm request bootstrap using the per-container /tmp readiness marker.
 */
function wasmerTryFastBootstrapFromMarker(Application $app): bool
{
    $markerFile = wasmerMarkerPath($app->basePath());
    if (! is_file($markerFile)) {
        return false;
    }

    $raw = @file_get_contents($markerFile);
    if (! is_string($raw) || $raw === '') {
        return false;
    }

    $data = json_decode($raw, true);
    if (! is_array($data) || ! isset($data['storage']) || ! is_string($data['storage'])) {
        return false;
    }

    $currentTarget = wasmerGetEnv('DB_DATABASE') ?? wasmerGetEnv('DB_NAME') ?? '';
    if (($data['target'] ?? '') !== $currentTarget) {
        return false;
    }

    if (! is_dir($data['storage'] . '/framework/views')) {
        return false;
    }

    if ($data['storage'] !== $app->storagePath()) {
        $app->useStoragePath($data['storage']);
    }

    return true;
}

/**
 * Read a non-empty environment variable from $_ENV, $_SERVER, or getenv().
 */
function wasmerGetEnv(string $key): ?string
{
    $value = $_ENV[$key] ?? $_SERVER[$key] ?? getenv($key);

    if (! is_string($value) || $value === '') {
        return null;
    }

    return $value;
}

/**
 * Set an environment variable if it is not already defined.
 */
function wasmerSetEnvIfMissing(string $key, string $value): void
{
    if (wasmerGetEnv($key) !== null) {
        return;
    }

    $_ENV[$key] = $value;
    $_SERVER[$key] = $value;
    @putenv($key . '=' . $value);
}

/**
 * Load missing env entries from app.yaml when running without .env.
 */
function wasmerLoadAppYamlEnvIfNeeded(string $basePath): void
{
    if (
        is_file($basePath . '/.env')
        || (PHP_SAPI === 'cli' && wasmerGetEnv('APP_ENV') === 'testing')
    ) {
        return;
    }

    $appYamlPath = $basePath . '/app.yaml';
    if (! is_file($appYamlPath) || ! is_readable($appYamlPath)) {
        return;
    }

    $lines = @file($appYamlPath, FILE_IGNORE_NEW_LINES);
    if (! is_array($lines)) {
        return;
    }

    $inEnvSection = false;

    foreach ($lines as $rawLine) {
        $trimmed = trim($rawLine);
        if ($trimmed === '' || str_starts_with($trimmed, '#')) {
            continue;
        }

        $isTopLevel = $rawLine !== '' && $rawLine[0] !== ' ' && $rawLine[0] !== "\t";

        if (! $inEnvSection) {
            if ($isTopLevel && preg_match('/^env\s*:\s*$/', $trimmed) === 1) {
                $inEnvSection = true;
            }
            continue;
        }

        if ($isTopLevel) {
            break;
        }

        $colonPos = strpos($trimmed, ':');
        if ($colonPos === false) {
            continue;
        }

        $key = trim(substr($trimmed, 0, $colonPos));
        $val = trim(substr($trimmed, $colonPos + 1));

        if ($key === '') {
            continue;
        }

        if (
            strlen($val) >= 2
            && (
                ($val[0] === '"' && $val[strlen($val) - 1] === '"')
                || ($val[0] === "'" && $val[strlen($val) - 1] === "'")
            )
        ) {
            $val = substr($val, 1, -1);
        }

        wasmerSetEnvIfMissing($key, $val);
    }
}

/**
 * Ensure all required Laravel storage subdirectories exist and are writable.
 * Falls back to sys_get_temp_dir()/marirasa-storage when /app/storage is read-only.
 */
function wasmerEnsureWritableStorage(Application $app): string
{
    $primaryStorage = $app->storagePath();

    if (wasmerPrepareStorageTree($primaryStorage)) {
        return $primaryStorage;
    }

    $fallbackStorage = rtrim(sys_get_temp_dir(), '/\\') . '/marirasa-storage';
    wasmerPrepareStorageTree($fallbackStorage);
    $app->useStoragePath($fallbackStorage);

    return $fallbackStorage;
}

/**
 * Create required Laravel storage subdirectories and verify real write access.
 */
function wasmerPrepareStorageTree(string $storageRoot): bool
{
    $subdirectories = [
        'app/private',
        'app/public',
        'framework/cache/data',
        'framework/sessions',
        'framework/testing',
        'framework/views',
        'logs',
    ];

    foreach ($subdirectories as $subdir) {
        $dir = $storageRoot . '/' . $subdir;
        if (! is_dir($dir)) {
            @mkdir($dir, 0775, true);
        }
    }

    $viewsDir = $storageRoot . '/framework/views';
    if (! is_dir($viewsDir)) {
        return false;
    }

    $probeFile = $viewsDir . '/.wasmer-write-probe-' . (string) getmypid();
    $written = @file_put_contents($probeFile, 'ok');
    if ($written === false) {
        return false;
    }

    @unlink($probeFile);

    return true;
}

/**
 * Sync Wasmer Managed MySQL environment variables (such as DB_NAME) into Laravel config.
 */
function wasmerConfigureMysqlRuntime(Application $app): void
{
    $isWasmer = PHP_OS_FAMILY === 'Unknown' || str_starts_with($app->basePath(), '/app');
    $connection = $app->bound('config')
        ? (string) $app['config']->get('database.default', 'mysql')
        : (wasmerGetEnv('DB_CONNECTION') ?? 'mysql');

    // If Wasmer Managed MySQL env vars are injected, prefer mysql even if an old DB_CONNECTION=sqlite env remains.
    if ($isWasmer && $connection === 'sqlite' && (wasmerGetEnv('DB_HOST') !== null || wasmerGetEnv('DB_NAME') !== null)) {
        $connection = 'mysql';
        $_ENV['DB_CONNECTION'] = 'mysql';
        $_SERVER['DB_CONNECTION'] = 'mysql';
        @putenv('DB_CONNECTION=mysql');
        if ($app->bound('config')) {
            $app['config']->set('database.default', 'mysql');
        }
    }

    if ($connection !== 'mysql' && $connection !== 'mariadb') {
        return;
    }

    $dbName = wasmerGetEnv('DB_DATABASE') ?? wasmerGetEnv('DB_NAME');
    if ($dbName !== null) {
        wasmerSetEnvIfMissing('DB_DATABASE', $dbName);
        if ($app->bound('config')) {
            $app['config']->set("database.connections.{$connection}.database", $dbName);
        }
    }

    if ($app->bound('config')) {
        $map = [
            'DB_HOST' => 'host',
            'DB_PORT' => 'port',
            'DB_USERNAME' => 'username',
            'DB_PASSWORD' => 'password',
        ];

        foreach ($map as $envKey => $configKey) {
            $value = wasmerGetEnv($envKey);
            if ($value !== null) {
                $app['config']->set("database.connections.{$connection}.{$configKey}", $value);
            }
        }
    }
}

/**
 * Serve files from storage/app/public on /storage/... when present.
 *
 * Returns true if the response was sent, or false to fall through to Laravel.
 */
function wasmerTryServePublicStorage(string $storageRoot, string $uri): bool
{
    $method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
    if (! in_array($method, ['GET', 'HEAD'], true) || ! str_starts_with($uri, '/storage/')) {
        return false;
    }

    $relative = substr($uri, strlen('/storage/'));
    if ($relative === '' || str_contains($relative, '..') || str_contains($relative, "\0")) {
        http_response_code(404);
        exit;
    }

    $storagePublicReal = realpath($storageRoot . '/app/public');
    $storageFile = realpath($storageRoot . '/app/public/' . $relative);

    if (
        $storagePublicReal === false
        || $storageFile === false
        || ! str_starts_with($storageFile, $storagePublicReal . DIRECTORY_SEPARATOR)
        || ! is_file($storageFile)
    ) {
        return false;
    }

    $contentType = wasmerDetectMimeType($storageFile);
    header('Content-Type: ' . $contentType);
    header('Content-Length: ' . (string) filesize($storageFile));
    header('Cache-Control: public, max-age=3600');
    header('X-Content-Type-Options: nosniff');

    if ($method !== 'HEAD') {
        readfile($storageFile);
    }

    return true;
}

/**
 * Resolve a safe Content-Type header for a served public storage file.
 */
function wasmerDetectMimeType(string $filePath): string
{
    $extension = strtolower(pathinfo($filePath, PATHINFO_EXTENSION));
    $mimeMap = [
        'jpg' => 'image/jpeg',
        'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'gif' => 'image/gif',
        'webp' => 'image/webp',
        'svg' => 'image/svg+xml',
        'pdf' => 'application/pdf',
        'txt' => 'text/plain; charset=utf-8',
        'css' => 'text/css; charset=utf-8',
        'js' => 'application/javascript; charset=utf-8',
        'json' => 'application/json',
    ];

    if (isset($mimeMap[$extension])) {
        return $mimeMap[$extension];
    }

    $detected = function_exists('mime_content_type') ? @mime_content_type($filePath) : false;

    return is_string($detected) && $detected !== '' ? $detected : 'application/octet-stream';
}
