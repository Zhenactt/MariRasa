<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('payments', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained()->cascadeOnDelete();
            $table->string('method'); // Saldoku | COD | QRIS | VA | e-Wallet
            $table->string('provider')->nullable(); // gateway: midtrans / xendit ...
            $table->string('status')->default('pending'); // pending | paid | failed | refunded | expired
            $table->decimal('amount', 14, 2)->default(0);
            $table->string('reference')->nullable()->unique(); // id transaksi gateway
            $table->json('payload')->nullable(); // payload webhook
            $table->timestamp('paid_at')->nullable();
            $table->timestamps();
        });

        Schema::create('payouts', function (Blueprint $table) {
            $table->id();
            $table->string('payout_number')->unique(); // payout_xxxxx
            $table->foreignId('user_id')->constrained()->cascadeOnDelete(); // driver / mitra
            $table->string('role')->default('driver'); // driver | seller
            $table->decimal('amount', 14, 2);
            $table->decimal('fee', 14, 2)->default(0);
            $table->string('method'); // GoPay | Mandiri | BCA | DANA ...
            $table->string('account_number')->nullable();
            $table->string('account_name')->nullable();
            $table->string('status')->default('pending'); // pending | approved | paid | rejected
            $table->string('reference')->nullable();
            $table->text('notes')->nullable();
            $table->timestamp('processed_at')->nullable();
            $table->foreignId('processed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
        });

        Schema::create('reviews', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained()->cascadeOnDelete();
            $table->foreignId('customer_id')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('store_id')->nullable()->constrained()->nullOnDelete();
            $table->foreignId('driver_id')->nullable()->constrained('users')->nullOnDelete();
            $table->unsignedTinyInteger('store_rating')->nullable();
            $table->unsignedTinyInteger('driver_rating')->nullable();
            $table->text('comment')->nullable();
            $table->boolean('is_hidden')->default(false); // moderasi konten
            $table->foreignId('moderated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
        });

        Schema::create('chat_messages', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->nullable()->constrained()->nullOnDelete();
            $table->foreignId('sender_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('receiver_id')->constrained('users')->cascadeOnDelete();
            $table->text('message');
            $table->boolean('is_read')->default(false);
            $table->boolean('is_flagged')->default(false); // moderasi konten
            $table->timestamps();
            $table->index(['sender_id', 'receiver_id']);
        });

        Schema::create('audit_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->string('action'); // created | updated | deleted | kyc.approved | payout.paid ...
            $table->nullableMorphs('auditable');
            $table->json('old_values')->nullable();
            $table->json('new_values')->nullable();
            $table->string('ip_address', 45)->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        foreach (['audit_logs', 'chat_messages', 'reviews', 'payouts', 'payments'] as $t) {
            Schema::dropIfExists($t);
        }
    }
};
