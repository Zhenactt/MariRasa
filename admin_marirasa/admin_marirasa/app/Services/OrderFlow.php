<?php

namespace App\Services;

use App\Models\AuditLog;
use App\Models\Delivery;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Payment;
use App\Models\Product;
use App\Models\Store;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/**
 * Order Lock & alur pesanan.
 * DB::transaction() bersama lockForUpdate() pada MySQL InnoDB menjaga
 * perubahan status dan stok antar pembeli/mitra/driver tetap atomik.
 */
class OrderFlow
{
    /** Ongkir mengikuti aturan aplikasi: <= 3 km Rp8.000, selebihnya Rp10.000. */
    public static function deliveryFee(float $distanceKm): float
    {
        return $distanceKm <= 3.0 ? 8000 : 10000;
    }

    /** Checkout: pesanan Ready dan Pre-Order dipisah menjadi dua order. */
    public function checkout(User $customer, Store $store, array $items, string $address, string $paymentMethod): array
    {
        return DB::transaction(function () use ($customer, $store, $items, $address, $paymentMethod) {
            $ready = [];
            $po = [];
            foreach ($items as $row) {
                $product = Product::where('store_id', $store->id)->lockForUpdate()->findOrFail($row['product_id']);
                abort_unless($product->is_available && ! $product->is_flagged, 422, "Menu {$product->name} tidak tersedia");
                $entry = ['p' => $product, 'q' => (int) $row['quantity'], 'n' => $row['notes'] ?? ''];
                if ($product->is_preorder) {
                    $po[] = $entry;
                } else {
                    abort_if($product->stock < $entry['q'], 422, "Stok {$product->name} tidak mencukupi");
                    $ready[] = $entry;
                }
            }

            $distance = (float) $store->distance_km ?: 2.5;
            $fee = self::deliveryFee($distance);
            $suffix = Str::upper(Str::random(6));
            $orders = [];

            if ($ready) {
                $orders[] = $this->makeOrder($customer, $store, $ready, "MR-$suffix", false, $fee, $distance, $address, $paymentMethod);
            }
            if ($po) {
                // ongkir hanya ditagihkan sekali bila ada pesanan ready
                $orders[] = $this->makeOrder($customer, $store, $po, "PO-$suffix", true, $ready ? 0 : $fee, $distance, $address, $paymentMethod);
            }
            return $orders;
        });
    }

    private function makeOrder(User $c, Store $s, array $rows, string $number, bool $preorder, float $fee, float $distance, string $address, string $method): Order
    {
        $subtotal = collect($rows)->sum(fn ($r) => $r['p']->price * $r['q']);
        $isCod = Str::contains(Str::lower($method), ['tunai', 'cod']);
        $totalPrice = $subtotal + $fee;

        if ($method === 'Saldoku') {
            $wallet = Wallet::firstOrCreate(['user_id' => $c->id]);
            try {
                $wallet->applyTransaction('payment', -$totalPrice, "Pembayaran pesanan {$number}");
            } catch (\RuntimeException $e) {
                abort(422, 'Saldo Saldoku tidak mencukupi untuk pesanan ini');
            }
        } elseif ($method === 'Koin') {
            $wallet = Wallet::firstOrCreate(['user_id' => $c->id]);
            $coinsNeeded = (int) round($totalPrice);
            abort_if($wallet->coins < $coinsNeeded, 422, 'Koin tidak mencukupi untuk pesanan ini');
            $wallet->decrement('coins', $coinsNeeded);
        }

        $order = Order::create([
            'order_number' => $number, 'customer_id' => $c->id, 'store_id' => $s->id,
            'order_type' => $preorder ? 'Pre-Order' : 'Pengantaran',
            'customer_status' => $preorder ? 'Pre-Order' : 'Baru', 'seller_status' => 'Baru',
            'items_summary' => collect($rows)->map(fn ($r) => "{$r['q']}x {$r['p']->name}".($preorder ? ' (PO)' : ''))->join(', '),
            'subtotal' => $subtotal, 'delivery_fee' => $fee, 'total_price' => $totalPrice, 'distance_km' => $distance,
            'payment_method' => $method, 'payment_status' => $isCod ? 'pending' : 'paid',
            'delivery_address' => $address, 'estimated_minutes' => $s->delivery_time_minutes, 'is_preorder' => $preorder,
        ]);

        foreach ($rows as $r) {
            OrderItem::create([
                'order_id' => $order->id, 'product_id' => $r['p']->id,
                'product_name' => $r['p']->name.($preorder ? ' (PO)' : ''), 'unit_price' => $r['p']->price,
                'quantity' => $r['q'], 'subtotal' => $r['p']->price * $r['q'], 'notes' => $r['n'],
            ]);
            if (! $preorder) {
                $r['p']->decrement('stock', $r['q']);
            }
        }

        Payment::create([
            'order_id' => $order->id, 'method' => $method, 'provider' => $isCod ? null : 'wallet',
            'status' => $isCod ? 'pending' : 'paid', 'amount' => $order->total_price,
            'reference' => 'PAY-'.$number, 'paid_at' => $isCod ? null : now(),
        ]);

        return $order;
    }

    /** Mitra memperbarui status. 'Siap Diambil' memunculkan antrean kurir (deliveries). */
    public function sellerUpdate(Order $order, string $status): Order
    {
        return DB::transaction(function () use ($order, $status) {
            $order = Order::lockForUpdate()->findOrFail($order->id);
            abort_if(in_array($order->seller_status, ['Selesai', 'Ditolak']), 409, 'Pesanan sudah final');

            $order->seller_status = $status;
            $order->customer_status = match ($status) {
                'Baru' => 'Baru', 'Diproses' => 'Diproses', 'Siap Diambil' => 'Menunggu Kurir',
                'Selesai' => 'Selesai', 'Ditolak' => 'Dibatalkan', default => $status,
            };

            if ($status === 'Siap Diambil') {
                Delivery::firstOrCreate(['order_id' => $order->id], [
                    'status' => 'Menunggu Kurir',
                    'pickup_address' => $order->store->address,
                    'dropoff_address' => $order->delivery_address,
                    'distance_km' => $order->distance_km,
                    'delivery_fee' => $order->delivery_fee,
                    'driver_earning' => $order->delivery_fee,
                    'cod_amount' => Str::contains(Str::lower($order->payment_method), ['tunai', 'cod']) ? $order->total_price : 0,
                ]);
            }
            if ($status === 'Ditolak') {
                Delivery::where('order_id', $order->id)->where('status', 'Menunggu Kurir')->update(['status' => 'Dibatalkan']);
                if ($order->payment_status === 'paid' && $order->customer_id) {
                    if ($order->payment_method === 'Saldoku') {
                        Wallet::firstOrCreate(['user_id' => $order->customer_id])
                            ->applyTransaction('refund', (float) $order->total_price, "Refund pesanan ditolak {$order->order_number}", $order);
                    } elseif ($order->payment_method === 'Koin') {
                        Wallet::firstOrCreate(['user_id' => $order->customer_id])
                            ->increment('coins', (int) round((float) $order->total_price));
                    }
                }
                $order->payment_status = $order->payment_status === 'paid' ? 'refunded' : $order->payment_status;
            }
            $order->save();
            AuditLog::record("order.seller_{$status}", $order);
            return $order;
        });
    }
}
