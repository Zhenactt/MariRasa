<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Delivery;
use App\Models\DeliveryTrackingPoint;
use App\Models\DriverProfile;
use App\Models\Order;
use App\Models\Payout;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/** Driver Dispatch, GPS Tracking, Payment & Payout (sisi Driver). */
class DriverController extends Controller
{
    public static function profileJson(User $u, DriverProfile $p): array
    {
        return [
            'driverId' => (string) $u->id, 'name' => $u->name, 'email' => $u->email, 'phone' => $u->phone ?? '',
            'vehicleType' => $p->vehicle_type, 'vehicleName' => $p->vehicle_name, 'plateNumber' => $p->plate_number,
            'serviceArea' => $p->service_area, 'rating' => (float) $p->rating, 'completedDeliveries' => (int) $p->total_deliveries,
            'isOnline' => (bool) $p->is_online, 'isVerified' => $p->kyc_status === 'verified', 'kycStatus' => $p->kyc_status,
            'kycNotes' => $p->kyc_notes, 'avatarPath' => $p->photo_path ?? 'assets/images/ahmad_kurir.png',
        ];
    }

    private static function deliveryJson(Delivery $d): array
    {
        $o = $d->order->loadMissing(['store', 'customer', 'items']);
        $dr = $d->driver?->driverProfile;
        return [
            'orderId' => $o->order_number, 'storeId' => (string) $o->store_id, 'storeName' => $o->store->name,
            'storeAddress' => $d->pickup_address ?? $o->store->address, 'customerId' => (string) $o->customer_id,
            'customerName' => $o->customer?->name ?? 'Pelanggan MariRasa', 'customerAddress' => $d->dropoff_address,
            'customerPhone' => $o->customer?->phone ?? '', 'itemsSummary' => $o->items_summary,
            'items' => $o->items->map(fn ($i) => ['name' => $i->product_name, 'qty' => (int) $i->quantity, 'size' => $i->size_text]),
            'orderTotal' => (float) $o->total_price, 'deliveryFee' => (float) $d->delivery_fee, 'paymentMethod' => $o->payment_method,
            'isCod' => $d->cod_amount > 0, 'codAmount' => (float) $d->cod_amount, 'distanceKm' => (float) $d->distance_km,
            'estimatedMinutes' => (int) $o->estimated_minutes, 'status' => $d->status, 'isPreOrder' => (bool) $o->is_preorder,
            'assignedDriverId' => $d->driver_id ? (string) $d->driver_id : null, 'assignedDriverName' => $d->driver?->name,
            'assignedVehicleInfo' => $dr ? "{$dr->vehicle_name} • {$dr->plate_number}" : null,
            'deliveryNote' => $d->delivery_note ?? '', 'orderTime' => $o->created_at->format('H:i'),
            'createdAt' => $o->created_at->toIso8601String(), 'completedAt' => $d->delivered_at?->toIso8601String(),
        ];
    }

    private function profile(Request $r): DriverProfile
    {
        return DriverProfile::where('user_id', $r->user()->id)->firstOrFail();
    }

    public function profileShow(Request $r): JsonResponse
    {
        return response()->json(['driver' => self::profileJson($r->user(), $this->profile($r))]);
    }

    public function profileUpdate(Request $r): JsonResponse
    {
        $d = $r->validate([
            'name' => 'sometimes|string|max:255', 'phone' => 'sometimes|string', 'vehicle_type' => 'sometimes|string',
            'vehicle_name' => 'sometimes|string', 'plate_number' => 'sometimes|string', 'service_area' => 'sometimes|string',
            'photo_path' => 'sometimes|string',
        ]);
        $p = $this->profile($r);
        $r->user()->update(collect($d)->only(['name', 'phone'])->all());
        $p->update(collect($d)->except(['name', 'phone'])->all());
        return response()->json(['message' => 'Profil diperbarui', 'driver' => self::profileJson($r->user()->fresh(), $p->fresh())]);
    }

    public function toggleOnline(Request $r): JsonResponse
    {
        $online = $r->validate(['is_online' => 'required|boolean'])['is_online'];
        $p = $this->profile($r);
        abort_if($online && $p->kyc_status !== 'verified', 403, 'Akun driver belum lolos verifikasi KYC');
        $p->update(['is_online' => $online, 'last_seen_at' => now()]);
        return response()->json(['isOnline' => $online]);
    }

    /** GPS Tracking: dipanggil berkala oleh aplikasi driver. */
    public function location(Request $r): JsonResponse
    {
        $d = $r->validate(['latitude' => 'required|numeric|between:-90,90', 'longitude' => 'required|numeric|between:-180,180', 'order_id' => 'nullable|string']);
        $p = $this->profile($r);
        $p->update(['last_latitude' => $d['latitude'], 'last_longitude' => $d['longitude'], 'last_seen_at' => now()]);
        if (! empty($d['order_id'])) {
            $del = Delivery::whereHas('order', fn ($q) => $q->where('order_number', $d['order_id']))
                ->where('driver_id', $r->user()->id)->whereIn('status', ['Menuju Toko', 'Sedang Diantar'])->first();
            $del && DeliveryTrackingPoint::create(['delivery_id' => $del->id, 'latitude' => $d['latitude'], 'longitude' => $d['longitude'], 'recorded_at' => now()]);
        }
        return response()->json(['message' => 'Lokasi tercatat']);
    }

    public function dashboard(Request $r): JsonResponse
    {
        $u = $r->user();
        $p = $this->profile($r);
        $today = Delivery::where('driver_id', $u->id)->where('status', 'Selesai')->whereDate('delivered_at', today());
        $active = Delivery::with('order.store')->where('driver_id', $u->id)->whereIn('status', ['Menuju Toko', 'Sedang Diantar'])->get();
        $available = Delivery::with('order.store')->where('status', 'Menunggu Kurir')->latest()->get();

        return response()->json([
            'profile' => self::profileJson($u, $p), 'todayEarnings' => (float) (clone $today)->sum('driver_earning'),
            'todayTrips' => (clone $today)->count(), 'targetTrips' => 10,
            'availableCount' => $available->count(), 'activeCount' => $active->count(),
            'activeDelivery' => $active->first() ? self::deliveryJson($active->first()) : null,
            'availableDeliveries' => $p->is_online ? $available->map(fn ($d) => self::deliveryJson($d)) : [],
        ]);
    }

    public function deliveries(Request $r): JsonResponse
    {
        $scope = $r->query('scope', 'available');
        $q = Delivery::with(['order.store', 'order.customer', 'order.items', 'driver.driverProfile']);
        match ($scope) {
            'active' => $q->where('driver_id', $r->user()->id)->whereIn('status', ['Menuju Toko', 'Sedang Diantar']),
            'history' => $q->where('driver_id', $r->user()->id)->where('status', 'Selesai')->orderByDesc('delivered_at'),
            default => $q->where('status', 'Menunggu Kurir')->latest(),
        };
        return response()->json(['deliveries' => $q->get()->map(fn ($d) => self::deliveryJson($d))]);
    }

    public function show(Request $r, string $orderNumber): JsonResponse
    {
        return response()->json(['delivery' => self::deliveryJson($this->findDelivery($orderNumber))]);
    }

    private function findDelivery(string $orderNumber): Delivery
    {
        return Delivery::whereHas('order', fn ($q) => $q->where('order_number', $orderNumber))->firstOrFail();
    }

    /** Ambil pengantaran. Atomic lock memastikan hanya satu driver yang berhasil. */
    public function accept(Request $r, string $orderNumber): JsonResponse
    {
        $p = $this->profile($r);
        abort_unless($p->is_online, 409, 'Aktifkan status online untuk mengambil pengantaran');
        abort_unless($p->kyc_status === 'verified', 403, 'Akun driver belum diverifikasi');

        DB::transaction(function () use ($r, $orderNumber) {
            $d = Delivery::lockForUpdate()->findOrFail($this->findDelivery($orderNumber)->id);
            abort_unless($d->status === 'Menunggu Kurir' && ! $d->driver_id, 409, 'Pengantaran sudah diambil driver lain');
            $d->update(['status' => 'Menuju Toko', 'driver_id' => $r->user()->id, 'assigned_at' => now()]);
            Order::whereKey($d->order_id)->update(['driver_id' => $r->user()->id, 'customer_status' => 'Kurir Menuju Toko', 'locked_at' => now()]);
        });
        return response()->json(['message' => 'Pengantaran diambil'] + ['delivery' => self::deliveryJson($this->findDelivery($orderNumber)->fresh(['order', 'driver.driverProfile']))]);
    }

    public function pickup(Request $r, string $orderNumber): JsonResponse
    {
        $this->transition($r, $orderNumber, 'Menuju Toko', 'Sedang Diantar', 'Sedang Diantar', ['picked_up_at' => now()]);
        return response()->json(['message' => 'Pesanan dijemput, sedang diantar']);
    }

    public function release(Request $r, string $orderNumber): JsonResponse
    {
        DB::transaction(function () use ($r, $orderNumber) {
            $d = Delivery::lockForUpdate()->findOrFail($this->findDelivery($orderNumber)->id);
            abort_unless($d->driver_id === $r->user()->id && $d->status === 'Menuju Toko', 409, 'Pengantaran tidak dapat dilepas');
            $d->update(['status' => 'Menunggu Kurir', 'driver_id' => null, 'assigned_at' => null]);
            Order::whereKey($d->order_id)->update(['driver_id' => null, 'customer_status' => 'Menunggu Kurir', 'locked_at' => null]);
        });
        return response()->json(['message' => 'Pengantaran dikembalikan ke antrean']);
    }

    public function complete(Request $r, string $orderNumber): JsonResponse
    {
        $data = $r->validate(['delivery_note' => 'nullable|string|max:255', 'proof_photo_path' => 'nullable|string']);

        DB::transaction(function () use ($r, $orderNumber, $data) {
            $d = Delivery::lockForUpdate()->findOrFail($this->findDelivery($orderNumber)->id);
            abort_unless($d->driver_id === $r->user()->id && $d->status === 'Sedang Diantar', 409, 'Pengantaran tidak dapat diselesaikan');
            $d->update(['status' => 'Selesai', 'delivered_at' => now(), 'delivery_note' => $data['delivery_note'] ?? null, 'proof_photo_path' => $data['proof_photo_path'] ?? null]);

            $order = Order::findOrFail($d->order_id);
            $order->update(['customer_status' => 'Selesai', 'seller_status' => 'Selesai', 'is_completed' => true, 'payment_status' => 'paid']);
            $order->payments()->where('status', 'pending')->update(['status' => 'paid', 'paid_at' => now()]);

            $wallet = Wallet::firstOrCreate(['user_id' => $r->user()->id]);
            $wallet->applyTransaction('earning', (float) $d->driver_earning, "Ongkir Pesanan {$order->order_number}", $d);
            $this->profile($r)->increment('total_deliveries');
        });
        return response()->json(['message' => 'Pengantaran selesai']);
    }

    private function transition(Request $r, string $orderNumber, string $from, string $to, string $customerStatus, array $extra = []): void
    {
        DB::transaction(function () use ($r, $orderNumber, $from, $to, $customerStatus, $extra) {
            $d = Delivery::lockForUpdate()->findOrFail($this->findDelivery($orderNumber)->id);
            abort_unless($d->driver_id === $r->user()->id && $d->status === $from, 409, 'Status pengantaran tidak valid');
            $d->update(['status' => $to] + $extra);
            Order::whereKey($d->order_id)->update(['customer_status' => $customerStatus]);
        });
    }

    public function earnings(Request $r): JsonResponse
    {
        $period = $r->query('period', 'Hari Ini');
        $q = Delivery::where('driver_id', $r->user()->id)->where('status', 'Selesai');
        match ($period) {
            'Minggu Ini' => $q->whereBetween('delivered_at', [now()->startOfWeek(), now()->endOfWeek()]),
            'Bulan Ini' => $q->whereYear('delivered_at', now()->year)->whereMonth('delivered_at', now()->month),
            default => $q->whereDate('delivered_at', today()),
        };
        $total = (float) (clone $q)->sum('driver_earning');
        $trips = (clone $q)->count();
        $wallet = Wallet::firstOrCreate(['user_id' => $r->user()->id]);

        return response()->json([
            'period' => $period, 'walletBalance' => (float) $wallet->balance, 'totalEarnings' => $total, 'totalTrips' => $trips,
            'avgEarningsPerTrip' => $trips ? $total / $trips : 0,
            'transactions' => $wallet->transactions()->limit(30)->get()->map(fn ($t) => [
                'id' => (string) $t->id, 'title' => $t->description, 'amount' => (float) $t->amount,
                'isWithdrawal' => $t->type === 'payout', 'createdAt' => $t->created_at->toIso8601String(),
            ]),
        ]);
    }

    /** Tarik Saldo: saldo ditahan saat pengajuan, dicairkan admin lewat panel Filament. */
    public function withdraw(Request $r): JsonResponse
    {
        $d = $r->validate(['amount' => 'required|numeric|min:10000', 'method' => 'required|string', 'account_number' => 'required|string', 'account_name' => 'nullable|string']);
        abort_unless($this->profile($r)->kyc_status === 'verified', 403, 'Akun driver belum diverifikasi');

        $payout = DB::transaction(function () use ($r, $d) {
            $wallet = Wallet::firstOrCreate(['user_id' => $r->user()->id]);
            $payout = Payout::create([
                'payout_number' => 'payout_'.Str::lower(Str::random(8)), 'user_id' => $r->user()->id, 'role' => 'driver',
                'amount' => $d['amount'], 'method' => $d['method'], 'account_number' => $d['account_number'],
                'account_name' => $d['account_name'] ?? $r->user()->name, 'status' => 'pending',
            ]);
            try {
                $wallet->applyTransaction('payout', -(float) $d['amount'], "Penarikan Saldo ke {$d['method']}", $payout);
            } catch (\RuntimeException $e) {
                abort(422, $e->getMessage());
            }
            return $payout;
        });
        AuditLog::record('payout.requested', $payout);
        return response()->json(['message' => 'Permintaan penarikan dikirim, menunggu persetujuan admin', 'payoutId' => $payout->payout_number], 201);
    }

    public function payouts(Request $r): JsonResponse
    {
        return response()->json(['payouts' => Payout::where('user_id', $r->user()->id)->latest()->get()->map(fn ($p) => [
            'id' => $p->payout_number, 'amount' => (float) $p->amount, 'method' => $p->method, 'status' => $p->status, 'createdAt' => $p->created_at->toIso8601String(),
        ])]);
    }
}
