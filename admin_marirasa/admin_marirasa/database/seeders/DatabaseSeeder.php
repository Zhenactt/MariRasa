<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\ChatMessage;
use App\Models\Delivery;
use App\Models\DriverProfile;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Payment;
use App\Models\Payout;
use App\Models\Product;
use App\Models\Review;
use App\Models\Store;
use App\Models\StoreHour;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    private function user(string $code, string $name, string $email, string $phone, string $role, string $pass, array $roles = [], string $kyc = 'verified'): User
    {
        $u = User::updateOrCreate(['email' => $email], [
            'code' => $code, 'name' => $name, 'phone' => $phone, 'role' => $role, 'owner_name' => $name,
            'password' => $pass, 'kyc_status' => $kyc, 'is_active' => true,
        ]);
        foreach (array_unique(array_merge($roles, [$role])) as $r) {
            $u->grantRole($r);
        }
        Wallet::firstOrCreate(['user_id' => $u->id]);
        return $u;
    }

    public function run(): void
    {
        $admin = $this->user('admin_001', 'Admin MariRasa', 'admin@marirasa.id', '081122334455', 'admin', 'password123', ['admin']);

        $andi = $this->user('usr_001', 'Andi Ulin', 'demo@email.com', '081234567890', 'customer', 'password123', ['customer'], 'none');
        Wallet::where('user_id', $andi->id)->update(['balance' => 125000, 'coins' => 3450, 'vouchers_count' => 3]);

        $sellers = [];
        foreach ([
            ['seller_001', 'Tumbas Segar', 'seller@marirasa.id', '081987654321'],
            ['seller_lauk', 'Lauk Marinasi', 'seller.lauk@marirasa.id', '081234567802'],
            ['seller_iwak', 'Iwak Marinasi BJB', 'seller.iwak@marirasa.id', '081234567803'],
            ['seller_mamang', 'Mamang Ikan BJB', 'seller.mamang@marirasa.id', '081234567804'],
        ] as [$code, $name, $email, $phone]) {
            $sellers[$code] = $this->user($code, $name, $email, $phone, 'seller', '12345678', ['customer', 'seller']);
        }

        // Driver demo (sesuai aplikasi: driver_001 / Ahmad Kurir)
        $driver = $this->user('driver_001', 'Ahmad Kurir', 'driver@marirasa.id', '081234567899', 'driver', '12345678', ['customer', 'driver']);
        $dp = DriverProfile::updateOrCreate(['user_id' => $driver->id], [
            'vehicle_type' => 'Motor', 'vehicle_name' => 'Honda Vario 125', 'plate_number' => 'DA 4892 BB',
            'service_area' => 'Banjarbaru & Sekitarnya', 'ktp_number' => '6372010101900001', 'kyc_status' => 'verified',
            'verified_at' => now(), 'verified_by' => $admin->id, 'is_online' => true, 'rating' => 4.9,
            'reviews_count' => 38, 'total_deliveries' => 142, 'photo_path' => 'assets/images/ahmad_kurir.png',
        ]);
        Wallet::where('user_id', $driver->id)->update(['balance' => 68000]);

        // Driver baru menunggu verifikasi KYC
        $newDriver = $this->user('driver_002', 'Rahmat Hidayat', 'rahmat.driver@marirasa.id', '081355500123', 'driver', '12345678', ['customer', 'driver'], 'pending');
        DriverProfile::updateOrCreate(['user_id' => $newDriver->id], [
            'vehicle_type' => 'Motor', 'vehicle_name' => 'Yamaha NMAX', 'plate_number' => 'DA 1204 KL',
            'ktp_number' => '6372010202950002', 'kyc_status' => 'pending',
        ]);

        // Kategori
        $cs = Category::firstOrCreate(['kind' => 'store', 'name' => 'Toko Marinasi']);
        Category::firstOrCreate(['kind' => 'store', 'name' => 'Rumah Makan']);
        $cAyam = Category::firstOrCreate(['kind' => 'product', 'name' => 'Marinasi Ayam']);
        $cIkan = Category::firstOrCreate(['kind' => 'product', 'name' => 'Marinasi Ikan']);

        // Toko
        $stores = [];
        foreach ([
            ['s1', 'seller_001', 'Tumbas Segar', 'Aneka lauk marinasi siap masak', 'Jalan Karang Anyar 2, Banjarbaru', 1.2, 4.9, 'assets/images/resto_banner.png', '32-45rb'],
            ['s2', 'seller_lauk', 'Lauk Marinasi', 'Olahan ayam bumbu meresap', 'Jl. Ahmad Yani Km 34, Banjarbaru', 3.1, 4.8, 'assets/images/ayam_ketumbar.png', '35-50rb'],
            ['s3', 'seller_iwak', 'Iwak Marinasi BJB', 'Ikan marinasi rempah khas Kalimantan', 'Jl. Panglima Batur, Banjarbaru', 3.8, 4.7, 'assets/images/lele_bumbu.png', '30-45rb'],
            ['s4', 'seller_mamang', 'Mamang Ikan BJB', 'Pepes & marinasi ikan segar harian', 'Jl. Panglima Batur Timur, Banjarbaru', 1.8, 4.85, 'assets/images/papuyu_bumbu.png', '35-55rb'],
        ] as [$code, $sk, $name, $sub, $addr, $dist, $rating, $img, $range]) {
            $stores[$code] = Store::updateOrCreate(['code' => $code], [
                'seller_id' => $sellers[$sk]->id, 'category_id' => $cs->id, 'name' => $name, 'subtitle' => $sub,
                'address' => $addr, 'phone' => $sellers[$sk]->phone, 'email' => $sellers[$sk]->email,
                'is_verified' => true, 'is_open' => true, 'rating' => $rating, 'reviews_count' => 40,
                'distance_km' => $dist, 'delivery_time_minutes' => 15, 'image_path' => $img, 'price_range' => $range,
                'tags' => ['Halal', 'Higienis'],
            ]);
            StoreHour::firstOrCreate(['store_id' => $stores[$code]->id, 'label' => 'Senin - Minggu'], ['value' => '08:00 - 20:00', 'position' => 1]);
        }

        // Menu
        $products = [];
        foreach ([
            ['p1', 's1', $cAyam, 'Ayam Ketumbar 1 box', 35000, 'assets/images/ayam_ketumbar.png', false, 20],
            ['p2', 's1', $cIkan, 'Tongkol Bumbu 1 box', 32000, 'assets/images/tongkol_bumbu.png', false, 15],
            ['p3', 's1', $cIkan, 'Lele Bumbu 1 box', 30000, 'assets/images/lele_bumbu.png', false, 12],
            ['p4', 's1', $cIkan, 'Papuyu Bumbu 1 box', 45000, 'assets/images/papuyu_bumbu.png', true, 0],
            ['p5', 's2', $cAyam, 'Ayam bawang putih 1 box', 35000, 'assets/images/ayam_ketumbar.png', false, 15],
            ['p6', 's3', $cAyam, 'Ayam terasi daun jeruk 1 box', 35000, 'assets/images/img-placeholder 1.png', true, 0],
            ['p7', 's4', $cIkan, 'Pepes patin 1 box', 35000, 'assets/images/img-placeholder 1-1.png', false, 6],
        ] as [$code, $sc, $cat, $name, $price, $img, $po, $stock]) {
            $products[$code] = Product::updateOrCreate(['code' => $code], [
                'store_id' => $stores[$sc]->id, 'category_id' => $cat->id, 'name' => $name, 'price' => $price,
                'image_path' => $img, 'is_preorder' => $po, 'stock' => $stock, 'preorder_eta' => $po ? 'PO 1 Hari' : 'Ready',
                'is_favorite' => in_array($code, ['p1', 'p4']),
            ]);
        }

        // Pesanan: selesai (dengan driver), sedang diantar, menunggu kurir, baru, PO
        $mk = function (string $no, array $o, array $items, ?array $del = null, ?array $pay = null) use ($andi, $stores, $products, $driver) {
            $store = $stores[$o['store']];
            $subtotal = collect($items)->sum(fn ($i) => $products[$i[0]]->price * $i[1]);
            $fee = $o['fee'] ?? 8000;
            $order = Order::updateOrCreate(['order_number' => $no], [
                'customer_id' => $andi->id, 'store_id' => $store->id, 'driver_id' => $del && $del['driver'] ? $driver->id : null,
                'order_type' => $o['po'] ?? false ? 'Pre-Order' : 'Pengantaran', 'customer_status' => $o['cs'], 'seller_status' => $o['ss'],
                'items_summary' => collect($items)->map(fn ($i) => "{$i[1]}x {$products[$i[0]]->name}")->join(', '),
                'subtotal' => $subtotal, 'delivery_fee' => $fee, 'total_price' => $subtotal + $fee, 'distance_km' => $store->distance_km,
                'payment_method' => $o['pay'] ?? 'Saldoku', 'payment_status' => $o['ps'] ?? 'paid',
                'delivery_address' => 'Jl. Panglima Batur No. 18, Banjarbaru', 'estimated_minutes' => 15,
                'is_preorder' => $o['po'] ?? false, 'is_completed' => $o['cs'] === 'Selesai',
            ]);
            foreach ($items as [$pc, $qty]) {
                OrderItem::firstOrCreate(['order_id' => $order->id, 'product_id' => $products[$pc]->id], [
                    'product_name' => $products[$pc]->name, 'unit_price' => $products[$pc]->price, 'quantity' => $qty,
                    'subtotal' => $products[$pc]->price * $qty,
                ]);
            }
            Payment::updateOrCreate(['reference' => 'PAY-'.$no], [
                'order_id' => $order->id, 'method' => $o['pay'] ?? 'Saldoku', 'provider' => ($o['pay'] ?? 'Saldoku') === 'Saldoku' ? 'wallet' : null,
                'status' => $o['ps'] ?? 'paid', 'amount' => $order->total_price, 'paid_at' => ($o['ps'] ?? 'paid') === 'paid' ? now() : null,
            ]);
            if ($del) {
                Delivery::updateOrCreate(['order_id' => $order->id], [
                    'driver_id' => $del['driver'] ? $driver->id : null, 'status' => $del['status'], 'pickup_address' => $store->address,
                    'dropoff_address' => $order->delivery_address, 'distance_km' => $store->distance_km, 'delivery_fee' => $fee,
                    'driver_earning' => $fee, 'cod_amount' => ($o['pay'] ?? '') === 'COD' ? $order->total_price : 0,
                    'assigned_at' => $del['driver'] ? now()->subMinutes(30) : null,
                    'delivered_at' => $del['status'] === 'Selesai' ? now()->subMinutes(10) : null,
                    'delivery_note' => $del['note'] ?? null,
                ]);
            }
            return $order;
        };

        $done1 = $mk('MR-892112', ['store' => 's2', 'cs' => 'Selesai', 'ss' => 'Selesai', 'fee' => 9500], [['p5', 2]], ['driver' => true, 'status' => 'Selesai', 'note' => 'Dititipkan di meja teras']);
        $mk('MR-908234', ['store' => 's1', 'cs' => 'Sedang Diantar', 'ss' => 'Siap Diambil'], [['p1', 1]], ['driver' => true, 'status' => 'Sedang Diantar']);
        $mk('MR-908301', ['store' => 's2', 'cs' => 'Menunggu Kurir', 'ss' => 'Siap Diambil', 'pay' => 'COD', 'ps' => 'pending', 'fee' => 9000], [['p5', 2]], ['driver' => false, 'status' => 'Menunggu Kurir']);
        $mk('MR-908302', ['store' => 's4', 'cs' => 'Menunggu Kurir', 'ss' => 'Siap Diambil', 'fee' => 10000], [['p7', 1]], ['driver' => false, 'status' => 'Menunggu Kurir']);
        $mk('MR-908400', ['store' => 's1', 'cs' => 'Baru', 'ss' => 'Baru'], [['p2', 1], ['p3', 1]]);
        $mk('PO-441209', ['store' => 's1', 'cs' => 'Pre-Order', 'ss' => 'Diproses', 'po' => true, 'fee' => 8000], [['p4', 2]]);

        Review::updateOrCreate(['order_id' => $done1->id], [
            'customer_id' => $andi->id, 'store_id' => $stores['s2']->id, 'driver_id' => $driver->id,
            'store_rating' => 5, 'driver_rating' => 5, 'comment' => 'Ayamnya enak, kurir ramah dan cepat!',
        ]);

        Payout::updateOrCreate(['payout_number' => 'payout_demo001'], [
            'user_id' => $driver->id, 'role' => 'driver', 'amount' => 50000, 'method' => 'GoPay',
            'account_number' => '081234567899', 'account_name' => 'Ahmad Kurir', 'status' => 'pending',
        ]);

        ChatMessage::firstOrCreate(['order_id' => $done1->id, 'sender_id' => $driver->id, 'message' => 'Kurir sedang menuju alamat Anda.'], ['receiver_id' => $andi->id, 'is_read' => true]);
        ChatMessage::firstOrCreate(['order_id' => $done1->id, 'sender_id' => $andi->id, 'message' => 'Baik, saya tunggu di teras ya.'], ['receiver_id' => $driver->id, 'is_read' => true]);
    }
}
