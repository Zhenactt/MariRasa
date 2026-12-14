<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class DeliveryTrackingPoint extends Model
{
    public $timestamps = false;

    protected $fillable = ['delivery_id', 'latitude', 'longitude', 'recorded_at'];

    protected $casts = ['recorded_at' => 'datetime'];
}
