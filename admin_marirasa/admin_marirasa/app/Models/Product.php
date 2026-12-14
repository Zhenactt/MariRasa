<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Product extends Model
{
    protected $fillable = [
        'code', 'store_id', 'category_id', 'name', 'subtitle', 'description', 'price', 'original_price',
        'image_path', 'discount_tag', 'is_available', 'is_preorder', 'stock', 'preorder_eta', 'is_favorite', 'is_flagged',
    ];

    protected $casts = [
        'is_available' => 'boolean',
        'is_preorder' => 'boolean',
        'is_favorite' => 'boolean',
        'is_flagged' => 'boolean',
    ];

    public function store(): BelongsTo
    {
        return $this->belongsTo(Store::class);
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }
}
