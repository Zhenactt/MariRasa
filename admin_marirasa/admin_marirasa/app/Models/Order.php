<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Order extends Model
{
    protected $fillable = [
        'order_number', 'customer_id', 'store_id', 'driver_id', 'order_type', 'customer_status', 'seller_status',
        'items_summary', 'subtotal', 'delivery_fee', 'total_price', 'distance_km', 'payment_method', 'payment_status',
        'delivery_address', 'delivery_latitude', 'delivery_longitude', 'estimated_minutes', 'is_preorder',
        'is_completed', 'locked_at', 'notes',
    ];

    protected $casts = [
        'is_preorder' => 'boolean',
        'is_completed' => 'boolean',
        'locked_at' => 'datetime',
    ];

    public function customer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'customer_id');
    }

    public function store(): BelongsTo
    {
        return $this->belongsTo(Store::class);
    }

    public function driver(): BelongsTo
    {
        return $this->belongsTo(User::class, 'driver_id');
    }

    public function items(): HasMany
    {
        return $this->hasMany(OrderItem::class);
    }

    public function delivery(): HasOne
    {
        return $this->hasOne(Delivery::class);
    }

    public function payments(): HasMany
    {
        return $this->hasMany(Payment::class);
    }
}
