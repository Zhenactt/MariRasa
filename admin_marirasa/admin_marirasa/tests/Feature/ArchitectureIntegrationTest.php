<?php

namespace Tests\Feature;

use App\Models\Product;
use App\Models\Store;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ArchitectureIntegrationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_filament_admin_panel_enforces_rbac_and_renders_resources(): void
    {
        $this->get('/admin/login')->assertOk();

        // Pembeli tidak boleh masuk panel admin (RBAC 4 Peran)
        $customer = User::where('email', 'demo@email.com')->firstOrFail();
        $this->actingAs($customer)->get('/admin')->assertForbidden();

        // Admin dapat membuka dashboard dan seluruh resource utama
        $admin = User::where('email', 'admin@marirasa.id')->firstOrFail();
        $this->actingAs($admin);

        foreach ([
            '/admin',
            '/admin/orders',
            '/admin/deliveries',
            '/admin/driver-profiles',
            '/admin/stores',
            '/admin/products',
            '/admin/payments',
            '/admin/payouts',
            '/admin/reviews',
            '/admin/chat-messages',
            '/admin/audit-logs',
            '/admin/users',
        ] as $url) {
            $this->get($url)->assertOk();
        }
    }

    public function test_rest_api_auth_rbac_and_ready_po_split_checkout(): void
    {
        $this->getJson('/api/stores')->assertOk()->assertJsonCount(4, 'stores');

        // Login Pembeli
        $custRes = $this->postJson('/api/auth/login', [
            'email' => 'demo@email.com',
            'password' => 'password123',
            'role' => 'customer',
        ])->assertOk()->assertJsonStructure(['token', 'user', 'wallet']);
        $custToken = $custRes->json('token');

        // Token Pembeli tidak boleh mengakses endpoint Driver
        $this->withToken($custToken)->getJson('/api/driver/dashboard')->assertForbidden();

        // Checkout gabungan Ready + Pre-Order dipecah menjadi 2 pesanan terpisah
        $store = Store::where('code', 's1')->firstOrFail();
        $readyProduct = Product::where('code', 'p1')->firstOrFail();
        $poProduct = Product::where('code', 'p4')->firstOrFail();

        $checkout = $this->withToken($custToken)->postJson('/api/orders', [
            'store_id' => $store->id,
            'delivery_address' => 'Jl. Panglima Batur No. 18, Banjarbaru',
            'payment_method' => 'Saldoku',
            'items' => [
                ['product_id' => $readyProduct->id, 'quantity' => 1],
                ['product_id' => $poProduct->id, 'quantity' => 1],
            ],
        ])->assertCreated();

        $checkout->assertJsonCount(2, 'orders');
    }

    public function test_driver_api_dashboard_and_atomic_dispatch_flow(): void
    {
        $drvToken = $this->postJson('/api/auth/login', [
            'email' => 'driver@marirasa.id',
            'password' => '12345678',
            'role' => 'driver',
        ])->assertOk()->json('token');

        $this->withToken($drvToken)
            ->getJson('/api/driver/dashboard')
            ->assertOk()
            ->assertJsonStructure(['profile', 'todayEarnings', 'availableDeliveries']);

        // Ambil pengantaran MR-908301 -> pickup -> complete (saldo driver bertambah)
        $this->withToken($drvToken)->postJson('/api/driver/deliveries/MR-908301/accept')->assertOk();
        $this->withToken($drvToken)->postJson('/api/driver/deliveries/MR-908301/pickup')->assertOk();
        $this->withToken($drvToken)->postJson('/api/driver/deliveries/MR-908301/complete', [
            'delivery_note' => 'Diterima pembeli',
        ])->assertOk();
    }

    public function test_wallet_topup_seller_payouts_and_single_role_enforcement(): void
    {
        // Pembeli tidak bisa masuk sebagai Mitra dengan akun yang sama (1 akun = 1 peran)
        $this->postJson('/api/auth/login', [
            'email' => 'demo@email.com',
            'password' => 'password123',
            'role' => 'seller',
        ])->assertForbidden();

        // Top up saldo Saldoku oleh Pembeli
        $custToken = $this->postJson('/api/auth/login', [
            'email' => 'demo@email.com',
            'password' => 'password123',
            'role' => 'customer',
        ])->assertOk()->json('token');

        $this->withToken($custToken)->postJson('/api/wallet/topup', [
            'amount' => 50000,
        ])->assertOk()->assertJsonPath('wallet.balance', 175000);
    }

    public function test_seller_payouts_api(): void
    {
        $sellerToken = $this->postJson('/api/auth/login', [
            'email' => 'seller.lauk@marirasa.id',
            'password' => '12345678',
            'role' => 'seller',
        ])->assertOk()->json('token');

        $this->withToken($sellerToken)
            ->getJson('/api/seller/payouts')
            ->assertOk()
            ->assertJsonStructure(['withdrawableBalance', 'payouts']);

        $this->withToken($sellerToken)->postJson('/api/seller/payouts', [
            'amount' => 20000,
            'destination' => 'BCA 1234567890',
        ])->assertCreated()->assertJsonStructure(['message', 'payoutId']);
    }
}
