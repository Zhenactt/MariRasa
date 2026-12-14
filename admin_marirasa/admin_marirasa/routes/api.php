<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CatalogController;
use App\Http\Controllers\Api\ChatController;
use App\Http\Controllers\Api\DriverController;
use App\Http\Controllers\Api\OrderController;
use App\Http\Controllers\Api\SellerController;
use Illuminate\Support\Facades\Route;

// ── REST API Gateway ──────────────────────────────────────────────

Route::post('/auth/login', [AuthController::class, 'login'])->middleware('throttle:10,1');
Route::post('/auth/register', [AuthController::class, 'register'])->middleware('throttle:10,1');

Route::get('/stores', [CatalogController::class, 'stores']);
Route::get('/stores/{id}', [CatalogController::class, 'store']);
Route::get('/products', [CatalogController::class, 'products']);
Route::get('/products/{id}', [CatalogController::class, 'product']);

// Webhook Payment Gateway (tanpa token; diverifikasi signature)
Route::post('/payments/webhook', [ChatController::class, 'paymentWebhook']);

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/auth/me', [AuthController::class, 'me']);
    Route::post('/auth/logout', [AuthController::class, 'logout']);
    Route::post('/auth/fcm-token', [AuthController::class, 'updateFcmToken']);
    Route::post('/wallet/topup', [AuthController::class, 'topUpWallet']);

    // Chat & Notif
    Route::get('/orders/{orderNumber}/chat', [ChatController::class, 'index']);
    Route::post('/orders/{orderNumber}/chat', [ChatController::class, 'send']);

    // Pembeli
    Route::middleware('abilities:customer')->group(function () {
        Route::get('/orders', [OrderController::class, 'index']);
        Route::post('/orders', [OrderController::class, 'store']);
        Route::post('/orders/{orderNumber}/review', [OrderController::class, 'review']);
    });

    // Mitra Dapur
    Route::middleware('abilities:seller')->prefix('seller')->group(function () {
        Route::get('/dashboard', [SellerController::class, 'dashboard']);
        Route::get('/orders', [SellerController::class, 'orders']);
        Route::post('/orders/{orderNumber}/status', [SellerController::class, 'updateOrderStatus']);
        Route::get('/menus', [SellerController::class, 'menus']);
        Route::post('/menus', [SellerController::class, 'addMenu']);
        Route::put('/menus/{id}', [SellerController::class, 'updateMenu']);
        Route::delete('/menus/{id}', [SellerController::class, 'deleteMenu']);
        Route::put('/store', [SellerController::class, 'updateStore']);
        Route::get('/reports', [SellerController::class, 'reports']);
        Route::get('/payouts', [SellerController::class, 'payouts']);
        Route::post('/payouts', [SellerController::class, 'withdraw']);
    });

    // Driver
    Route::middleware('abilities:driver')->prefix('driver')->group(function () {
        Route::get('/profile', [DriverController::class, 'profileShow']);
        Route::put('/profile', [DriverController::class, 'profileUpdate']);
        Route::post('/online', [DriverController::class, 'toggleOnline']);
        Route::post('/location', [DriverController::class, 'location']);
        Route::get('/dashboard', [DriverController::class, 'dashboard']);
        Route::get('/deliveries', [DriverController::class, 'deliveries']); // ?scope=available|active|history
        Route::get('/deliveries/{orderNumber}', [DriverController::class, 'show']);
        Route::post('/deliveries/{orderNumber}/accept', [DriverController::class, 'accept']);
        Route::post('/deliveries/{orderNumber}/pickup', [DriverController::class, 'pickup']);
        Route::post('/deliveries/{orderNumber}/release', [DriverController::class, 'release']);
        Route::post('/deliveries/{orderNumber}/complete', [DriverController::class, 'complete']);
        Route::get('/earnings', [DriverController::class, 'earnings']);
        Route::get('/payouts', [DriverController::class, 'payouts']);
        Route::post('/payouts', [DriverController::class, 'withdraw']);
    });
});
