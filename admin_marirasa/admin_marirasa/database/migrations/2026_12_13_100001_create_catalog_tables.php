<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('user_roles', function (Blueprint $table) {
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('role'); // customer | seller | driver | admin
            $table->timestamps();
            $table->primary(['user_id', 'role']);
        });

        Schema::create('categories', function (Blueprint $table) {
            $table->id();
            $table->string('kind')->default('product'); // store | product
            $table->string('name');
            $table->string('icon')->nullable();
            $table->timestamps();
            $table->unique(['kind', 'name']);
        });

        Schema::create('stores', function (Blueprint $table) {
            $table->id();
            $table->string('code')->nullable()->unique();
            $table->foreignId('seller_id')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('category_id')->nullable()->constrained('categories')->nullOnDelete();
            $table->string('name');
            $table->string('subtitle')->nullable();
            $table->text('description')->nullable();
            $table->text('address')->nullable();
            $table->string('phone')->nullable();
            $table->string('email')->nullable();
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->boolean('is_halal_certified')->default(true);
            $table->boolean('is_open')->default(true);
            $table->boolean('is_verified')->default(false); // lolos KYC / moderasi admin
            $table->decimal('rating', 3, 2)->default(0);
            $table->unsignedInteger('reviews_count')->default(0);
            $table->decimal('distance_km', 5, 2)->default(0);
            $table->unsignedInteger('delivery_time_minutes')->default(15);
            $table->string('image_path')->nullable();
            $table->string('price_range')->default('20-50rb');
            $table->json('tags')->nullable();
            $table->timestamps();
        });

        Schema::create('store_hours', function (Blueprint $table) {
            $table->id();
            $table->foreignId('store_id')->constrained()->cascadeOnDelete();
            $table->string('label');
            $table->string('value');
            $table->unsignedInteger('position')->default(0);
            $table->timestamps();
        });

        Schema::create('products', function (Blueprint $table) {
            $table->id();
            $table->string('code')->nullable();
            $table->foreignId('store_id')->constrained()->cascadeOnDelete();
            $table->foreignId('category_id')->nullable()->constrained('categories')->nullOnDelete();
            $table->string('name');
            $table->string('subtitle')->nullable();
            $table->text('description')->nullable();
            $table->decimal('price', 12, 2)->default(0);
            $table->decimal('original_price', 12, 2)->nullable();
            $table->string('image_path')->nullable();
            $table->string('discount_tag')->nullable();
            $table->boolean('is_available')->default(true);
            $table->boolean('is_preorder')->default(false);
            $table->unsignedInteger('stock')->default(10);
            $table->string('preorder_eta')->default('Ready');
            $table->boolean('is_favorite')->default(false);
            $table->boolean('is_flagged')->default(false); // moderasi konten
            $table->timestamps();
        });
    }

    public function down(): void
    {
        foreach (['products', 'store_hours', 'stores', 'categories', 'user_roles'] as $t) {
            Schema::dropIfExists($t);
        }
    }
};
