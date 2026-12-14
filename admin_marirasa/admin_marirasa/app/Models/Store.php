<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Store extends Model
{
    protected $fillable = [
        'code', 'seller_id', 'category_id', 'name', 'subtitle', 'description', 'address', 'phone', 'email',
        'latitude', 'longitude', 'is_halal_certified', 'is_open', 'is_verified', 'rating', 'reviews_count',
        'distance_km', 'delivery_time_minutes', 'image_path', 'price_range', 'tags',
    ];

    protected $casts = [
        'is_halal_certified' => 'boolean',
        'is_open' => 'boolean',
        'is_verified' => 'boolean',
        'tags' => 'array',
    ];

    public function seller(): BelongsTo
    {
        return $this->belongsTo(User::class, 'seller_id');
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function hours(): HasMany
    {
        return $this->hasMany(StoreHour::class)->orderBy('position');
    }

    public function products(): HasMany
    {
        return $this->hasMany(Product::class);
    }

    public function orders(): HasMany
    {
        return $this->hasMany(Order::class);
    }
}
