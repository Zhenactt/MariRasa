<?php

namespace App\Providers;

use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\URL;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        if (function_exists('wasmerConfigureMysqlRuntime')) {
            wasmerConfigureMysqlRuntime($this->app);
        }
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        if (
            config('app.force_https')
            || str_starts_with((string) config('app.url'), 'https://')
            || str_ends_with((string) request()->getHost(), '.wasmer.app')
        ) {
            URL::forceScheme('https');
        }

        $this->ensureWasmerManagedDatabaseInitialized();
    }

    /**
     * Auto-migrate and seed once when switched to Wasmer Managed MySQL/PostgreSQL.
     */
    private function ensureWasmerManagedDatabaseInitialized(): void
    {
        $isWasmer = PHP_OS_FAMILY === 'Unknown' || str_starts_with(base_path(), '/app');
        $driver = (string) config('database.default');

        if (! $isWasmer || ! in_array($driver, ['mysql', 'mariadb', 'pgsql'], true)) {
            return;
        }

        $marker = storage_path('framework/.wasmer-db-migrated');
        if (is_file($marker)) {
            return;
        }

        try {
            if (! Schema::hasTable('users')) {
                Artisan::call('migrate', ['--force' => true, '--seed' => true]);
            }

            @file_put_contents($marker, date('c'));
        } catch (\Throwable) {
            // Defer cleanly if database is temporarily unreachable during boot.
        }
    }
}
