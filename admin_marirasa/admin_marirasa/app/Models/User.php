<?php

namespace App\Models;

use Filament\Models\Contracts\FilamentUser;
use Filament\Panel;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable implements FilamentUser
{
    use HasApiTokens, HasFactory, Notifiable;

    public const ROLES = ['admin' => 'Admin', 'seller' => 'Mitra Dapur', 'driver' => 'Driver', 'customer' => 'Pembeli'];

    protected $fillable = [
        'code', 'name', 'email', 'phone', 'role', 'owner_name', 'avatar_url',
        'kyc_status', 'fcm_token', 'is_active', 'password',
    ];

    protected $hidden = ['password', 'remember_token'];

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'is_active' => 'boolean',
        ];
    }

    /** RBAC: hanya Admin (aktif) yang dapat membuka panel Filament. */
    public function canAccessPanel(Panel $panel): bool
    {
        return $this->is_active && $this->hasRole('admin');
    }

    public function userRoles(): HasMany
    {
        return $this->hasMany(UserRole::class);
    }

    public function roleNames(): array
    {
        return $this->userRoles->pluck('role')->push($this->role)->unique()->values()->all();
    }

    public function hasRole(string $role): bool
    {
        return $this->role === $role || $this->userRoles()->where('role', $role)->exists();
    }

    public function grantRole(string $role): void
    {
        $this->userRoles()->firstOrCreate(['role' => $role]);
    }

    public function stores(): HasMany
    {
        return $this->hasMany(Store::class, 'seller_id');
    }

    public function orders(): HasMany
    {
        return $this->hasMany(Order::class, 'customer_id');
    }

    public function wallet(): HasOne
    {
        return $this->hasOne(Wallet::class);
    }

    public function driverProfile(): HasOne
    {
        return $this->hasOne(DriverProfile::class);
    }
}
