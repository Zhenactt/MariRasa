<?php

namespace App\Filament\Widgets;

use App\Models\Delivery;
use App\Models\DriverProfile;
use App\Models\Order;
use App\Models\Payout;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

class StatsOverview extends StatsOverviewWidget
{
    protected static ?int $sort = 1;

    protected function getStats(): array
    {
        $gmv = Order::where('customer_status', '!=', 'Dibatalkan')->sum('total_price');
        $activeOrders = Order::whereNotIn('customer_status', ['Selesai', 'Dibatalkan'])->count();
        $poOrders = Order::where('is_preorder', true)->whereNotIn('customer_status', ['Selesai', 'Dibatalkan'])->count();
        $waitingDispatch = Delivery::where('status', 'Menunggu Kurir')->count();
        $onlineDrivers = DriverProfile::where('is_online', true)->where('kyc_status', 'verified')->count();
        $pendingKyc = DriverProfile::where('kyc_status', 'pending')->count();
        $pendingPayout = Payout::where('status', 'pending')->sum('amount');
        $pendingPayoutCount = Payout::where('status', 'pending')->count();

        return [
            Stat::make('Total Transaksi (GMV)', 'Rp '.number_format((float) $gmv, 0, ',', '.'))
                ->description("{$activeOrders} pesanan aktif ({$poOrders} Pre-Order)")
                ->descriptionIcon('heroicon-m-banknotes')
                ->color('success')
                ->chart([35000, 67000, 90000, 140000, (float) $gmv]),

            Stat::make('Antrean Driver Dispatch', (string) $waitingDispatch)
                ->description("{$onlineDrivers} driver online & terverifikasi")
                ->descriptionIcon('heroicon-m-truck')
                ->color($waitingDispatch > 0 ? 'warning' : 'info'),

            Stat::make('Verifikasi KYC Menunggu', (string) $pendingKyc)
                ->description('Driver & Mitra perlu ditinjau')
                ->descriptionIcon('heroicon-m-identification')
                ->color($pendingKyc > 0 ? 'warning' : 'success'),

            Stat::make('Payout Menunggu', 'Rp '.number_format((float) $pendingPayout, 0, ',', '.'))
                ->description("{$pendingPayoutCount} pengajuan penarikan saldo")
                ->descriptionIcon('heroicon-m-credit-card')
                ->color($pendingPayoutCount > 0 ? 'danger' : 'success'),
        ];
    }
}
