<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Models\Review;
use App\Models\Store;
use App\Services\OrderFlow;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Order (Ready/PO) sisi Pembeli + ulasan. */
class OrderController extends Controller
{
    public static function json(Order $o): array
    {
        $o->loadMissing(['store.hours', 'items.product.category', 'driver.driverProfile']);
        $d = $o->driver;
        return [
            'orderId' => $o->order_number, 'storeId' => (string) $o->store_id, 'storeName' => $o->store->name,
            'storeImagePath' => $o->store->image_path ?? 'assets/images/resto_banner.png', 'items' => $o->items_summary,
            'totalPrice' => (float) $o->total_price, 'deliveryFee' => (float) $o->delivery_fee, 'status' => $o->customer_status,
            'orderTime' => $o->created_at->format('d M Y, H:i').' • '.$o->order_type, 'estimatedMinutes' => (int) $o->estimated_minutes,
            'isCompleted' => (bool) $o->is_completed, 'isPreOrder' => (bool) $o->is_preorder,
            'deliveryAddress' => $o->delivery_address, 'paymentMethod' => $o->payment_method, 'paymentStatus' => $o->payment_status,
            'createdAt' => $o->created_at->toIso8601String(),
            'store' => CatalogController::storeJson($o->store),
            'assignedDriverName' => $d?->name,
            'assignedVehicleInfo' => $d?->driverProfile ? "{$d->driverProfile->vehicle_name} • {$d->driverProfile->plate_number}" : null,
            'orderItems' => $o->items->map(fn ($i) => [
                'productId' => (string) $i->product_id, 'name' => $i->product_name, 'unitPrice' => (float) $i->unit_price,
                'quantity' => (int) $i->quantity, 'notes' => $i->notes ?? '', 'sizeText' => $i->size_text,
                'product' => $i->product
                    ? CatalogController::productJson($i->product)
                    : [
                        'id' => (string) ($i->product_id ?? ''),
                        'storeId' => (string) $o->store_id,
                        'name' => $i->product_name,
                        'price' => (float) $i->unit_price,
                        'imagePath' => $o->store->image_path ?? 'assets/images/ayam_ketumbar.png',
                        'isAvailable' => true,
                        'isPreOrder' => (bool) $o->is_preorder,
                        'stock' => 10,
                    ],
            ]),
        ];
    }

    public function index(Request $request): JsonResponse
    {
        $q = Order::with(['store', 'items', 'driver.driverProfile'])->where('customer_id', $request->user()->id);
        $request->query('type') === 'history'
            ? $q->whereIn('customer_status', ['Selesai', 'Dibatalkan'])
            : $q->whereNotIn('customer_status', ['Selesai', 'Dibatalkan']);

        return response()->json(['orders' => $q->latest()->get()->map(fn ($o) => self::json($o))]);
    }

    public function store(Request $request, OrderFlow $flow): JsonResponse
    {
        $data = $request->validate([
            'store_id' => 'required|exists:stores,id',
            'delivery_address' => 'required|string',
            'payment_method' => 'required|string',
            'items' => 'required|array|min:1',
            'items.*.product_id' => 'required|exists:products,id',
            'items.*.quantity' => 'required|integer|min:1',
            'items.*.notes' => 'nullable|string',
        ]);
        $store = Store::where('is_open', true)->where('is_verified', true)->findOrFail($data['store_id']);
        $orders = $flow->checkout($request->user(), $store, $data['items'], $data['delivery_address'], $data['payment_method']);

        return response()->json(['message' => 'Pesanan berhasil dibuat', 'orders' => collect($orders)->map(fn ($o) => self::json($o))], 201);
    }

    public function review(Request $request, string $orderNumber): JsonResponse
    {
        $data = $request->validate(['store_rating' => 'required|integer|between:1,5', 'driver_rating' => 'nullable|integer|between:1,5', 'comment' => 'nullable|string|max:500']);
        $order = Order::where('order_number', $orderNumber)->where('customer_id', $request->user()->id)->where('customer_status', 'Selesai')->firstOrFail();
        abort_if(Review::where('order_id', $order->id)->exists(), 409, 'Pesanan sudah diulas');

        Review::create($data + ['order_id' => $order->id, 'customer_id' => $order->customer_id, 'store_id' => $order->store_id, 'driver_id' => $order->driver_id]);

        $store = $order->store;
        $avg = Review::where('store_id', $store->id)->where('is_hidden', false)->selectRaw('AVG(store_rating) a, COUNT(*) c')->first();
        $store->update(['rating' => round($avg->a, 2), 'reviews_count' => $avg->c]);

        if ($order->driver_id && ! empty($data['driver_rating']) && ($p = $order->driver->driverProfile)) {
            $d = Review::where('driver_id', $order->driver_id)->whereNotNull('driver_rating')->where('is_hidden', false)->selectRaw('AVG(driver_rating) a, COUNT(*) c')->first();
            $p->update(['rating' => round($d->a, 2), 'reviews_count' => $d->c]);
        }
        return response()->json(['message' => 'Terima kasih atas ulasan Anda'], 201);
    }
}
