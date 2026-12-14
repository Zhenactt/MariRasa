<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Delivery extends Model
{
    public const STATUSES = ['Menunggu Kurir', 'Menuju Toko', 'Sedang Diantar', 'Selesai', 'Dibatalkan'];

    protected $fillable = [
        'order_id', 'driver_id', 'status', 'pickup_address', 'dropoff_address', 'distance_km', 'delivery_fee',
        'driver_earning', 'cod_amount', 'delivery_note', 'proof_photo_path', 'assigned_at', 'picked_up_at', 'delivered_at',
    ];

    protected $casts = [
        'assigned_at' => 'datetime',
        'picked_up_at' => 'datetime',
        'delivered_at' => 'datetime',
    ];

    public function order(): BelongsTo
    {
        return $this->belongsTo(Order::class);
    }

    public function driver(): BelongsTo
    {
        return $this->belongsTo(User::class, 'driver_id');
    }

    public function trackingPoints(): HasMany
    {
        return $this->hasMany(DeliveryTrackingPoint::class);
    }
}
