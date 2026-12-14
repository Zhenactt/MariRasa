<?php

namespace App\Filament\Widgets;

use App\Models\Order;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Filament\Widgets\TableWidget;
use Illuminate\Database\Eloquent\Builder;

class LatestOrders extends TableWidget
{
    protected static ?int $sort = 3;

    protected int|string|array $columnSpan = 'full';

    protected static ?string $heading = 'Pesanan Terbaru (Live Dispatch)';

    public function table(Table $table): Table
    {
        return $table
            ->query(fn (): Builder => Order::query()->with(['customer', 'store', 'driver'])->latest()->limit(6))
            ->columns([
                TextColumn::make('order_number')->label('No. Pesanan')->weight('bold'),
                TextColumn::make('customer.name')->label('Pembeli'),
                TextColumn::make('store.name')->label('Mitra Dapur'),
                TextColumn::make('driver.name')->label('Driver')->placeholder('Belum diambil'),
                TextColumn::make('order_type')->label('Tipe')->badge()->color(fn (string $state) => $state === 'Pre-Order' ? 'warning' : 'info'),
                TextColumn::make('customer_status')->label('Status')->badge()->color(fn (string $state) => match ($state) {
                    'Baru', 'Pre-Order' => 'gray',
                    'Diproses', 'Menunggu Kurir' => 'warning',
                    'Kurir Menuju Toko', 'Sedang Diantar' => 'info',
                    'Selesai' => 'success',
                    'Dibatalkan' => 'danger',
                    default => 'gray',
                }),
                TextColumn::make('total_price')->label('Total')->formatStateUsing(fn ($state) => 'Rp '.number_format((float) $state, 0, ',', '.')),
                TextColumn::make('created_at')->label('Waktu')->since(),
            ])
            ->paginated(false);
    }
}
