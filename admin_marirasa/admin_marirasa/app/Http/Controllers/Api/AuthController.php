<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Category;
use App\Models\DriverProfile;
use App\Models\Store;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;

/** Auth & Session: Sanctum token + RBAC 4 peran (customer, seller, driver, admin). */
class AuthController extends Controller
{
    public function login(Request $request): JsonResponse
    {
        $data = $request->validate([
            'email' => 'required|string',
            'password' => 'required|string',
            'role' => 'required|in:customer,seller,driver',
        ]);

        $user = User::where('email', strtolower(trim($data['email'])))->orWhere('phone', trim($data['email']))->first();
        if (! $user || ! $user->is_active || ! Hash::check($data['password'], $user->password)) {
            return response()->json(['message' => 'Email atau kata sandi tidak valid'], 401);
        }

        $role = $data['role'];
        if ($user->role !== $role && $user->role !== 'admin') {
            $roleLabels = User::ROLES;
            $actual = $roleLabels[$user->role] ?? $user->role;
            $expected = $roleLabels[$role] ?? $role;
            return response()->json([
                'message' => "Akun ini terdaftar sebagai {$actual} dan tidak dapat masuk sebagai {$expected}.",
            ], 403);
        }
        if ($role === 'driver' && ! $user->driverProfile) {
            return response()->json(['message' => 'Akun ini belum terdaftar sebagai driver'], 403);
        }
        if ($role === 'seller') {
            $user->grantRole('seller');
            $this->ensureStore($user);
        } elseif ($role === 'customer') {
            $user->grantRole('customer');
        }

        return $this->session($user, $role);
    }

    public function register(Request $request): JsonResponse
    {
        $v = Validator::make($request->all(), [
            'role' => 'required|in:customer,seller,driver',
            'name' => 'required|string|max:255',
            'email' => 'required|email',
            'phone' => 'required|string',
            'password' => 'required|string|min:6',
            'store_name' => 'required_if:role,seller|string|max:255',
            'address' => 'required_if:role,seller|string',
            'vehicle_type' => 'nullable|string',
            'vehicle_name' => 'nullable|string',
            'plate_number' => 'required_if:role,driver|string',
            'ktp_number' => 'nullable|string',
        ]);
        if ($v->fails()) {
            return response()->json(['message' => 'Validasi gagal', 'errors' => $v->errors()], 422);
        }
        $d = $v->validated();
        $role = $d['role'];
        $email = strtolower(trim($d['email']));
        $phone = trim($d['phone']);
        $conflict = User::where('email', $email)->orWhere('phone', $phone)->first();

        if ($conflict) {
            $actualLabel = User::ROLES[$conflict->role] ?? $conflict->role;
            return response()->json([
                'message' => "Email atau nomor telepon sudah terdaftar pada akun {$actualLabel}. Setiap peran wajib menggunakan akun terpisah.",
            ], 409);
        }

        $user = User::create([
            'name' => trim($d['name']), 'email' => $email, 'phone' => $phone,
            'role' => $role, 'owner_name' => $d['name'], 'password' => $d['password'],
            'kyc_status' => $role === 'customer' ? 'none' : 'pending',
        ]);
        $user->grantRole($role);

        if ($role === 'seller') {
            $this->ensureStore($user, $d['store_name'], $d['address'], $d['phone']);
            $user->update(['kyc_status' => 'pending']);
        }
        if ($role === 'driver') {
            DriverProfile::firstOrCreate(['user_id' => $user->id], [
                'vehicle_type' => $d['vehicle_type'] ?? 'Motor',
                'vehicle_name' => $d['vehicle_name'] ?? 'Motor Operasional',
                'plate_number' => strtoupper(trim($d['plate_number'])),
                'ktp_number' => $d['ktp_number'] ?? null,
                'kyc_status' => 'pending',
            ]);
            $user->update(['kyc_status' => 'pending']);
        }
        Wallet::firstOrCreate(['user_id' => $user->id]);

        return $this->session($user, $role, 201);
    }

    public function me(Request $request): JsonResponse
    {
        $user = $request->user();
        return response()->json($this->payload($user, $user->role));
    }

    public function topUpWallet(Request $request): JsonResponse
    {
        $data = $request->validate([
            'amount' => 'required|numeric|min:1000|max:10000000',
            'description' => 'nullable|string|max:255',
        ]);
        $user = $request->user();
        $wallet = Wallet::firstOrCreate(['user_id' => $user->id]);
        $tx = $wallet->applyTransaction(
            'topup',
            (float) $data['amount'],
            $data['description'] ?? 'Isi Saldo Saldoku'
        );
        AuditLog::record('wallet.topup', $wallet, [], ['amount' => (float) $data['amount']]);

        return response()->json([
            'message' => 'Saldo berhasil ditambahkan',
            'transactionId' => (string) $tx->id,
            'wallet' => [
                'balance' => (float) $wallet->balance,
                'coins' => (int) $wallet->coins,
                'vouchersCount' => (int) $wallet->vouchers_count,
            ],
        ]);
    }

    public function updateFcmToken(Request $request): JsonResponse
    {
        $request->user()->update(['fcm_token' => $request->validate(['fcm_token' => 'required|string'])['fcm_token']]);
        return response()->json(['message' => 'Token notifikasi diperbarui']);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();
        return response()->json(['message' => 'Logout berhasil']);
    }

    private function ensureStore(User $user, ?string $name = null, ?string $address = null, ?string $phone = null): Store
    {
        return Store::firstOrCreate(['seller_id' => $user->id], [
            'category_id' => Category::firstOrCreate(['kind' => 'store', 'name' => 'Toko Marinasi'])->id,
            'name' => $name ?: $user->name,
            'subtitle' => 'Toko baru MariRasa',
            'address' => $address ?: '',
            'phone' => $phone ?: ($user->phone ?? ''),
            'is_open' => false, // toko tertutup sampai profil dilengkapi & diverifikasi
        ]);
    }

    private function session(User $user, string $role, int $status = 200): JsonResponse
    {
        $token = $user->createToken($role.'-token', [$role])->plainTextToken;
        return response()->json(['token' => $token] + $this->payload($user, $role), $status);
    }

    private function payload(User $user, string $role): array
    {
        $wallet = $user->wallet ?: Wallet::create(['user_id' => $user->id]);
        $out = [
            'user' => [
                'id' => (string) $user->id, 'name' => $user->name, 'email' => $user->email,
                'phone' => $user->phone ?? '', 'role' => $role, 'roles' => $user->roleNames(),
                'ownerName' => $user->owner_name ?? '', 'kycStatus' => $user->kyc_status,
            ],
            'wallet' => ['balance' => (float) $wallet->balance, 'coins' => (int) $wallet->coins, 'vouchersCount' => (int) $wallet->vouchers_count],
        ];
        if ($role === 'driver' && ($p = $user->driverProfile)) {
            $out['driver'] = DriverController::profileJson($user, $p);
        }
        if ($role === 'seller' && ($s = $user->stores()->first())) {
            $out['store'] = ['id' => (string) $s->id, 'name' => $s->name, 'isOpen' => (bool) $s->is_open, 'isVerified' => (bool) $s->is_verified];
        }
        return $out;
    }
}
