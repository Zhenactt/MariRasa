<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Category;
use App\Models\Order;
use App\Models\Payout;
use App\Models\Product;
use App\Models\Store;
use App\Services\OrderFlow;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

/** Mitra Dapur: dashboard, pesanan, menu, laporan penjualan. */
class SellerController extends Controller
{
    private function store(Request $r): Store
    {
        return Store::where('seller_id', $r->user()->id)->firstOrFail();
    }

    private static function orderJson(Order $o): array
    {
        return [
            'orderId' => $o->order_number, 'customerName' => $o->customer?->name ?? 'Pelanggan MariRasa',
            'orderTime' => $o->created_at->format('H:i'), 'orderType' => $o->order_type, 'status' => $o->seller_status,
            'totalPrice' => (float) $o->total_price, 'isPreOrder' => (bool) $o->is_preorder,
            'deliveryAddress' => $o->delivery_address, 'paymentMethod' => $o->payment_method,
            'items' => $o->items->map(fn ($i) => ['name' => $i->product_name, 'qty' => (int) $i->quantity, 'size' => $i->size_text]),
        ];
    }

    public function dashboard(Request $r): JsonResponse
    {
        $s = $this->store($r);
        $q = fn () => Order::where('store_id', $s->id);
        return response()->json([
            'storeName' => $s->name,
            'todayRevenue' => (float) $q()->whereDate('created_at', today())->where('seller_status', 'Selesai')->sum('subtotal'),
            'activeOrdersCount' => $q()->whereIn('seller_status', ['Baru', 'Diproses', 'Siap Diambil'])->count(),
            'completedOrdersCount' => $q()->where('seller_status', 'Selesai')->count(),
            'recentOrders' => $q()->with(['customer', 'items'])->latest()->limit(5)->get()->map(fn ($o) => self::orderJson($o)),
        ]);
    }

    public function orders(Request $r): JsonResponse
    {
        $q = Order::with(['customer', 'items'])->where('store_id', $this->store($r)->id);
        $r->filled('status') && $r->status !== 'Semua' && $q->where('seller_status', $r->status);
        return response()->json(['orders' => $q->latest()->get()->map(fn ($o) => self::orderJson($o))]);
    }

    public function updateOrderStatus(Request $r, string $orderNumber, OrderFlow $flow): JsonResponse
    {
        $r->validate(['status' => 'required|in:Diproses,Siap Diambil,Selesai,Ditolak']);
        $order = Order::where('order_number', $orderNumber)->where('store_id', $this->store($r)->id)->firstOrFail();
        $order = $flow->sellerUpdate($order, $r->status);

        return response()->json(['message' => 'Status diperbarui', 'sellerStatus' => $order->seller_status, 'customerStatus' => $order->customer_status]);
    }

    public function menus(Request $r): JsonResponse
    {
        return response()->json(['menus' => Product::with('category')->where('store_id', $this->store($r)->id)->get()->map(fn ($p) => CatalogController::productJson($p))]);
    }

    public function addMenu(Request $r): JsonResponse
    {
        $d = $r->validate([
            'name' => 'required|string|max:255', 'price' => 'required|numeric|min:0', 'category' => 'nullable|string',
            'description' => 'nullable|string', 'stock' => 'nullable|integer|min:0', 'is_preorder' => 'nullable|boolean',
            'preorder_eta' => 'nullable|string', 'image_path' => 'nullable|string',
        ]);
        $p = Product::create([
            'store_id' => $this->store($r)->id,
            'category_id' => Category::firstOrCreate(['kind' => 'product', 'name' => $d['category'] ?? 'Makanan Utama'])->id,
            'name' => trim($d['name']), 'price' => $d['price'], 'description' => $d['description'] ?? null,
            'stock' => $d['stock'] ?? 10, 'is_preorder' => $d['is_preorder'] ?? false,
            'preorder_eta' => $d['preorder_eta'] ?? (($d['is_preorder'] ?? false) ? 'PO 1-2 Hari' : 'Ready'),
            'image_path' => $d['image_path'] ?? 'assets/images/ayam_ketumbar.png',
        ]);
        return response()->json(['message' => 'Menu ditambahkan', 'menu' => CatalogController::productJson($p)], 201);
    }

    public function updateMenu(Request $r, string $id): JsonResponse
    {
        $p = Product::where('store_id', $this->store($r)->id)->findOrFail($id);
        $p->update($r->only(['name', 'price', 'description', 'stock', 'is_available', 'is_preorder', 'preorder_eta', 'is_favorite']));
        return response()->json(['message' => 'Menu diperbarui']);
    }

    public function deleteMenu(Request $r, string $id): JsonResponse
    {
        Product::where('store_id', $this->store($r)->id)->findOrFail($id)->delete();
        return response()->json(['message' => 'Menu dihapus']);
    }

    public function updateStore(Request $r): JsonResponse
    {
        $s = $this->store($r);
        $s->update($r->only(['name', 'subtitle', 'description', 'address', 'phone', 'is_open', 'is_halal_certified', 'image_path']));
        return response()->json(['message' => 'Profil toko diperbarui']);
    }

    public function reports(Request $r): JsonResponse
    {
        $period = $r->query('period', 'Hari Ini');
        $q = Order::where('store_id', $this->store($r)->id)->where('seller_status', 'Selesai');
        match ($period) {
            'Minggu Ini' => $q->whereBetween('created_at', [now()->startOfWeek(), now()->endOfWeek()]),
            'Bulan Ini' => $q->whereYear('created_at', now()->year)->whereMonth('created_at', now()->month),
            default => $q->whereDate('created_at', today()),
        };
        $orders = $q->get();
        $revenue = (float) $orders->sum('subtotal');
        return response()->json([
            'period' => $period, 'totalRevenue' => $revenue, 'totalOrders' => $orders->count(),
            'avgOrderValue' => $orders->count() ? $revenue / $orders->count() : 0,
        ]);
    }

    public function payouts(Request $r): JsonResponse
    {
        $store = $this->store($r);
        $completedTotal = (float) Order::where('store_id', $store->id)
            ->where('seller_status', 'Selesai')
            ->sum('total_price');
        $payouts = Payout::where('user_id', $r->user()->id)
            ->where('role', 'seller')
            ->latest()
            ->get();
        $withdrawn = (float) $payouts->where('status', '!=', 'rejected')->sum('amount');

        return response()->json([
            'withdrawableBalance' => max(0.0, $completedTotal - $withdrawn),
            'payouts' => $payouts->map(fn ($p) => [
                'id' => $p->payout_number,
                'amount' => (float) $p->amount,
                'destination' => trim($p->method.' '.($p->account_number ?? '')),
                'status' => $p->status,
                'createdAt' => $p->created_at->toIso8601String(),
            ]),
        ]);
    }

    public function withdraw(Request $r): JsonResponse
    {
        $d = $r->validate([
            'amount' => 'required|numeric|min:1000',
            'destination' => 'required|string|max:255',
        ]);
        $store = $this->store($r);
        $completedTotal = (float) Order::where('store_id', $store->id)
            ->where('seller_status', 'Selesai')
            ->sum('total_price');
        $withdrawn = (float) Payout::where('user_id', $r->user()->id)
            ->where('role', 'seller')
            ->where('status', '!=', 'rejected')
            ->sum('amount');
        $available = max(0.0, $completedTotal - $withdrawn);
        abort_if((float) $d['amount'] > $available + 0.01, 422, 'Saldo penarikan mitra tidak mencukupi');

        $parts = preg_split('/\s+/', trim($d['destination']), 2);
        $payout = Payout::create([
            'payout_number' => 'payout_'.Str::lower(Str::random(8)),
            'user_id' => $r->user()->id,
            'role' => 'seller',
            'amount' => $d['amount'],
            'method' => $parts[0] ?? 'Transfer',
            'account_number' => $parts[1] ?? $d['destination'],
            'account_name' => $store->name,
            'status' => 'pending',
        ]);
        AuditLog::record('payout.seller_requested', $payout);

        return response()->json([
            'message' => 'Pengajuan pencairan mitra berhasil dikirim',
            'payoutId' => $payout->payout_number,
        ], 201);
    }
}
