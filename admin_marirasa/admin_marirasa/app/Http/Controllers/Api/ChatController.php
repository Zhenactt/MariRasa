<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\ChatMessage;
use App\Models\Order;
use App\Models\Payment;
use App\Models\Wallet;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Chat & Notif (per pesanan) dan webhook Payment Gateway. */
class ChatController extends Controller
{
    private function order(Request $r, string $orderNumber): Order
    {
        $o = Order::where('order_number', $orderNumber)->firstOrFail();
        $u = $r->user()->id;
        abort_unless(in_array($u, [$o->customer_id, $o->driver_id, $o->store->seller_id]), 403, 'Bukan peserta pesanan ini');
        return $o;
    }

    public function index(Request $r, string $orderNumber): JsonResponse
    {
        $o = $this->order($r, $orderNumber);
        $o->load([]);
        return response()->json(['messages' => ChatMessage::with('sender:id,name')->where('order_id', $o->id)->where('is_flagged', false)
            ->orderBy('id')->get()->map(fn ($m) => ['id' => $m->id, 'sender' => $m->sender->name, 'senderId' => (string) $m->sender_id,
                'message' => $m->message, 'time' => $m->created_at->format('H:i'), 'isMine' => $m->sender_id === $r->user()->id])]);
    }

    public function send(Request $r, string $orderNumber): JsonResponse
    {
        $d = $r->validate(['message' => 'required|string|max:500', 'receiver_id' => 'nullable|integer|exists:users,id']);
        $o = $this->order($r, $orderNumber);
        $me = $r->user()->id;
        $receiver = $d['receiver_id'] ?? ($me === $o->customer_id ? ($o->driver_id ?? $o->store->seller_id) : $o->customer_id);
        $m = ChatMessage::create(['order_id' => $o->id, 'sender_id' => $me, 'receiver_id' => $receiver, 'message' => $d['message']]);
        // Push FCM dikirim lewat queue worker (lihat config/marirasa.php)
        return response()->json(['id' => $m->id], 201);
    }

    /** Webhook payment gateway (QRIS / VA / e-Wallet). Diverifikasi dengan HMAC-SHA256. */
    public function paymentWebhook(Request $r): JsonResponse
    {
        $secret = config('marirasa.payment_webhook_secret');
        $sig = hash_hmac('sha256', $r->getContent(), (string) $secret);
        abort_unless($secret && hash_equals($sig, (string) $r->header('X-Signature')), 401, 'Signature tidak valid');

        $d = $r->validate(['reference' => 'required|string', 'status' => 'required|in:paid,failed,expired,refunded']);
        $payment = Payment::where('reference', $d['reference'])->firstOrFail();
        if ($payment->status !== $d['status']) {
            $payment->update(['status' => $d['status'], 'payload' => $r->all(), 'paid_at' => $d['status'] === 'paid' ? now() : $payment->paid_at]);
            $payment->order()->update(['payment_status' => $d['status']]);
            if ($d['status'] === 'refunded' && $payment->order->customer_id) {
                Wallet::firstOrCreate(['user_id' => $payment->order->customer_id])
                    ->applyTransaction('refund', (float) $payment->amount, "Refund {$payment->order->order_number}", $payment);
            }
        }
        return response()->json(['ok' => true]);
    }
}
