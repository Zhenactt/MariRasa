<?php

namespace App\Filament\Widgets;

use App\Models\Order;
use Filament\Widgets\ChartWidget;

class SalesRevenueChart extends ChartWidget
{
    protected static ?int $sort = 2;

    protected ?string $heading = 'Laporan Penjualan & Volume Pesanan (7 Hari)';

    protected function getData(): array
    {
        $days = collect(range(6, 0))->map(fn ($d) => now()->subDays($d));
        $labels = $days->map(fn ($d) => $d->format('d M'))->all();
        $counts = $days->map(fn ($d) => Order::whereDate('created_at', $d->toDateString())->count())->all();

        return [
            'datasets' => [
                [
                    'label' => 'Jumlah Pesanan (Ready & PO)',
                    'data' => $counts,
                    'borderColor' => '#EC4B6A',
                    'backgroundColor' => 'rgba(236, 75, 106, 0.15)',
                    'fill' => true,
                    'tension' => 0.35,
                ],
            ],
            'labels' => $labels,
        ];
    }

    protected function getType(): string
    {
        return 'line';
    }
}
