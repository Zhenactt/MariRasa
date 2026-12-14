<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('driver_profiles', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
            $table->string('vehicle_type')->default('Motor'); // Motor | Mobil | Sepeda
            $table->string('vehicle_name')->nullable(); // mis. Honda Vario 125
            $table->string('plate_number')->nullable();
            $table->string('service_area')->default('Banjarbaru & Sekitarnya');
            $table->string('photo_path')->nullable();
            // KYC
            $table->string('ktp_number')->nullable();
            $table->string('ktp_photo_path')->nullable();
            $table->string('sim_photo_path')->nullable();
            $table->string('kyc_status')->default('pending'); // pending | verified | rejected
            $table->text('kyc_notes')->nullable();
            $table->timestamp('verified_at')->nullable();
            $table->foreignId('verified_by')->nullable()->constrained('users')->nullOnDelete();
            // Operasional
            $table->boolean('is_online')->default(false);
            $table->decimal('last_latitude', 10, 7)->nullable();
            $table->decimal('last_longitude', 10, 7)->nullable();
            $table->timestamp('last_seen_at')->nullable();
            $table->decimal('rating', 3, 2)->default(0);
            $table->unsignedInteger('reviews_count')->default(0);
            $table->unsignedInteger('total_deliveries')->default(0);
            $table->timestamps();
        });

        Schema::create('deliveries', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->unique()->constrained()->cascadeOnDelete();
            $table->foreignId('driver_id')->nullable()->constrained('users')->nullOnDelete();
            // Menunggu Kurir | Menuju Toko | Mengantar | Selesai | Dibatalkan
            $table->string('status')->default('Menunggu Kurir');
            $table->text('pickup_address')->nullable();
            $table->text('dropoff_address')->nullable();
            $table->decimal('distance_km', 6, 2)->default(0);
            $table->decimal('delivery_fee', 12, 2)->default(0);
            $table->decimal('driver_earning', 12, 2)->default(0);
            $table->decimal('cod_amount', 12, 2)->default(0);
            $table->string('delivery_note')->nullable();
            $table->string('proof_photo_path')->nullable();
            $table->timestamp('assigned_at')->nullable();
            $table->timestamp('picked_up_at')->nullable();
            $table->timestamp('delivered_at')->nullable();
            $table->timestamps();
            $table->index(['driver_id', 'status']);
        });

        Schema::create('delivery_tracking_points', function (Blueprint $table) {
            $table->id();
            $table->foreignId('delivery_id')->constrained()->cascadeOnDelete();
            $table->decimal('latitude', 10, 7);
            $table->decimal('longitude', 10, 7);
            $table->timestamp('recorded_at')->useCurrent();
        });
    }

    public function down(): void
    {
        foreach (['delivery_tracking_points', 'deliveries', 'driver_profiles'] as $t) {
            Schema::dropIfExists($t);
        }
    }
};
