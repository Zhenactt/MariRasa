<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->string('code')->nullable()->unique()->after('id');
            $table->string('phone')->nullable()->after('email');
            // Peran utama: admin | seller | customer | driver  (RBAC 4 peran)
            $table->string('role')->default('customer')->after('phone');
            $table->string('owner_name')->nullable()->after('role');
            $table->string('avatar_url')->nullable()->after('owner_name');
            // Status KYC: none | pending | verified | rejected
            $table->string('kyc_status')->default('none')->after('avatar_url');
            $table->string('fcm_token')->nullable()->after('kyc_status');
            $table->boolean('is_active')->default(true)->after('fcm_token');
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn(['code', 'phone', 'role', 'owner_name', 'avatar_url', 'kyc_status', 'fcm_token', 'is_active']);
        });
    }
};
