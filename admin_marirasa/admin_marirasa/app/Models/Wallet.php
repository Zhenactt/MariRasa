<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Facades\DB;

class Wallet extends Model
{
    protected $fillable = ['user_id', 'balance', 'coins', 'vouchers_count'];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function transactions(): HasMany
    {
        return $this->hasMany(WalletTransaction::class)->latest();
    }

    /** Mutasi saldo atomik + ledger. $amount positif = masuk, negatif = keluar. */
    public function applyTransaction(string $type, float $amount, string $description, ?Model $reference = null): WalletTransaction
    {
        return DB::transaction(function () use ($type, $amount, $description, $reference) {
            $wallet = static::query()->lockForUpdate()->findOrFail($this->id);
            if ($wallet->balance + $amount < 0) {
                throw new \RuntimeException('Saldo tidak mencukupi');
            }
            $wallet->balance += $amount;
            $wallet->save();
            $this->balance = $wallet->balance;

            return $wallet->transactions()->create([
                'type' => $type,
                'amount' => $amount,
                'balance_after' => $wallet->balance,
                'description' => $description,
                'reference_type' => $reference?->getMorphClass(),
                'reference_id' => $reference?->getKey(),
            ]);
        });
    }
}
