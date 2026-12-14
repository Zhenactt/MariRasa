<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class DriverProfile extends Model
{
    protected $fillable = [
        'user_id', 'vehicle_type', 'vehicle_name', 'plate_number', 'service_area', 'photo_path', 'ktp_number',
        'ktp_photo_path', 'sim_photo_path', 'kyc_status', 'kyc_notes', 'verified_at', 'verified_by', 'is_online',
        'last_latitude', 'last_longitude', 'last_seen_at', 'rating', 'reviews_count', 'total_deliveries',
    ];

    protected $casts = [
        'is_online' => 'boolean',
        'verified_at' => 'datetime',
        'last_seen_at' => 'datetime',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function verifier(): BelongsTo
    {
        return $this->belongsTo(User::class, 'verified_by');
    }
}
