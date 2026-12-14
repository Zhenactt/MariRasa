<?php

return [
    // Secret HMAC untuk verifikasi webhook payment gateway
    'payment_webhook_secret' => env('PAYMENT_WEBHOOK_SECRET'),

    // Konfigurasi Maps & GPS dan Push (FCM) — diisi saat integrasi layanan eksternal
    'maps_api_key' => env('MAPS_API_KEY'),
    'fcm_server_key' => env('FCM_SERVER_KEY'),
];
