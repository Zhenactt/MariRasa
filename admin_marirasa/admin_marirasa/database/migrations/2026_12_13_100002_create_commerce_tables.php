<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('carts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('customer_id')->unique()->constrained('users')->cascadeOnDelete();
            $table->foreignId('store_id')->nullable()->constrained('stores')->nullOnDelete();
            $table->timestamps();
        });

        Schema::create('cart_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('cart_id')->constrained()->cascadeOnDelete();
            $table->foreignId('product_id')->constrained()->cascadeOnDelete();
            $table->unsignedInteger('quantity')->default(1);
            $table->string('notes')->nullable();
            $table->timestamps();
            $table->unique(['cart_id', 'product_id']);
        });

        Schema::create('orders', function (Blueprint $table) {
            $table->id();
            $table->string('order_number')->unique(); // MR-xxxxxx (ready) | PO-xxxxxx (pre-order)
            $table->foreignId('customer_id')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('store_id')->constrained()->restrictOnDelete();
            $table->foreignId('driver_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('order_type')->default('Pengantaran'); // Pengantaran | Pre-Order | Ambil Sendiri
            $table->string('customer_status')->default('Baru'); // Baru | Diproses | Menunggu Kurir | Kurir Menuju Toko | Sedang Diantar | Selesai | Dibatalkan
            $table->string('seller_status')->default('Baru');
            $table->text('items_summary')->nullable();
            $table->decimal('subtotal', 12, 2)->default(0);
            $table->decimal('delivery_fee', 12, 2)->default(0);
            $table->decimal('total_price', 12, 2)->default(0);
            $table->decimal('distance_km', 6, 2)->default(0);
            $table->string('payment_method')->default('Saldoku'); // Saldoku | Tunai / COD | QRIS | VA | e-Wallet
            $table->string('payment_status')->default('pending'); // pending | paid | failed | refunded
            $table->text('delivery_address')->nullable();
            $table->decimal('delivery_latitude', 10, 7)->nullable();
            $table->decimal('delivery_longitude', 10, 7)->nullable();
            $table->unsignedInteger('estimated_minutes')->default(15);
            $table->boolean('is_preorder')->default(false);
            $table->boolean('is_completed')->default(false);
            $table->timestamp('locked_at')->nullable(); // atomic order lock (BEGIN IMMEDIATE)
            $table->text('notes')->nullable();
            $table->timestamps();
            $table->index(['store_id', 'seller_status']);
            $table->index(['driver_id', 'customer_status']);
        });

        Schema::create('order_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained()->cascadeOnDelete();
            $table->foreignId('product_id')->nullable()->constrained()->nullOnDelete();
            $table->string('product_name'); // snapshot
            $table->decimal('unit_price', 12, 2)->default(0); // snapshot
            $table->unsignedInteger('quantity')->default(1);
            $table->decimal('subtotal', 12, 2)->default(0);
            $table->string('notes')->nullable();
            $table->string('size_text')->default('1 box');
            $table->timestamps();
        });

        Schema::create('wallets', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
            $table->decimal('balance', 14, 2)->default(0);
            $table->unsignedInteger('coins')->default(0);
            $table->unsignedInteger('vouchers_count')->default(0);
            $table->timestamps();
        });

        Schema::create('wallet_transactions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('wallet_id')->constrained()->cascadeOnDelete();
            $table->string('type'); // topup | payment | earning | payout | refund
            $table->decimal('amount', 14, 2); // + masuk, - keluar
            $table->decimal('balance_after', 14, 2)->default(0);
            $table->string('description')->nullable();
            $table->nullableMorphs('reference');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        foreach (['wallet_transactions', 'wallets', 'order_items', 'orders', 'cart_items', 'carts'] as $t) {
            Schema::dropIfExists($t);
        }
    }
};
