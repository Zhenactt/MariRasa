<?php

namespace App\Filament\Resources\Orders;

use App\Filament\Resources\Orders\Pages\CreateOrder;
use App\Filament\Resources\Orders\Pages\EditOrder;
use App\Filament\Resources\Orders\Pages\ListOrders;
use App\Models\Order;
use BackedEnum;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;
use UnitEnum;

class OrderResource extends Resource
{
    protected static ?string $model = Order::class;

    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-shopping-bag';

    protected static ?string $navigationLabel = 'Pesanan (Ready / PO)';

    protected static ?string $modelLabel = 'Pesanan';

    protected static ?string $pluralModelLabel = 'Pesanan';

    protected static string|UnitEnum|null $navigationGroup = 'Transaksi & Operasional';

    protected static ?int $navigationSort = 1;

    public static function getNavigationBadge(): ?string
    {
        $count = Order::whereNotIn('customer_status', ['Selesai', 'Dibatalkan'])->count();

        return $count > 0 ? (string) $count : null;
    }

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('order_number')->label('No. Pesanan')->required()->unique(ignoreRecord: true),
            Select::make('customer_id')->label('Pembeli')->relationship('customer', 'name')->searchable()->preload(),
            Select::make('store_id')->label('Mitra Dapur')->relationship('store', 'name')->searchable()->preload()->required(),
            Select::make('driver_id')->label('Driver')->relationship('driver', 'name')->searchable()->preload(),
            Select::make('order_type')->label('Tipe Pesanan')->options([
                'Pengantaran' => 'Pengantaran (Ready)',
                'Pre-Order' => 'Pre-Order (PO)',
                'Ambil Sendiri' => 'Ambil Sendiri',
            ])->required()->default('Pengantaran'),
            Select::make('customer_status')->label('Status Pembeli')->options([
                'Baru' => 'Baru',
                'Pre-Order' => 'Pre-Order',
                'Diproses' => 'Diproses',
                'Menunggu Kurir' => 'Menunggu Kurir',
                'Kurir Menuju Toko' => 'Kurir Menuju Toko',
                'Sedang Diantar' => 'Sedang Diantar',
                'Selesai' => 'Selesai',
                'Dibatalkan' => 'Dibatalkan',
            ])->required(),
            Select::make('seller_status')->label('Status Mitra')->options([
                'Baru' => 'Baru',
                'Diproses' => 'Diproses',
                'Siap Diambil' => 'Siap Diambil',
                'Selesai' => 'Selesai',
                'Ditolak' => 'Ditolak',
            ])->required(),
            Select::make('payment_status')->label('Status Pembayaran')->options([
                'pending' => 'Pending',
                'paid' => 'Lunas',
                'failed' => 'Gagal',
                'refunded' => 'Refund',
            ])->required(),
            TextInput::make('payment_method')->label('Metode Pembayaran')->default('Saldoku'),
            TextInput::make('subtotal')->label('Subtotal (Rp)')->numeric()->prefix('Rp')->required(),
            TextInput::make('delivery_fee')->label('Ongkir (Rp)')->numeric()->prefix('Rp')->default(8000),
            TextInput::make('total_price')->label('Total (Rp)')->numeric()->prefix('Rp')->required(),
            Textarea::make('items_summary')->label('Ringkasan Item')->columnSpanFull(),
            Textarea::make('delivery_address')->label('Alamat Pengantaran')->columnSpanFull(),
            Textarea::make('notes')->label('Catatan')->columnSpanFull(),
            Toggle::make('is_preorder')->label('Pre-Order (PO)'),
            Toggle::make('is_completed')->label('Selesai'),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('created_at', 'desc')
            ->columns([
                TextColumn::make('order_number')->label('No. Pesanan')->weight('bold')->searchable()->sortable(),
                TextColumn::make('customer.name')->label('Pembeli')->searchable(),
                TextColumn::make('store.name')->label('Mitra Dapur')->searchable(),
                TextColumn::make('driver.name')->label('Driver')->placeholder('Belum ada'),
                IconColumn::make('is_preorder')->label('PO')->boolean(),
                TextColumn::make('customer_status')->label('Status')->badge()->color(fn (string $state) => match ($state) {
                    'Baru', 'Pre-Order' => 'gray',
                    'Diproses', 'Menunggu Kurir' => 'warning',
                    'Kurir Menuju Toko', 'Sedang Diantar' => 'info',
                    'Selesai' => 'success',
                    'Dibatalkan' => 'danger',
                    default => 'gray',
                }),
                TextColumn::make('payment_status')->label('Bayar')->badge()->color(fn (string $state) => match ($state) {
                    'paid' => 'success',
                    'pending' => 'warning',
                    'refunded' => 'info',
                    default => 'danger',
                }),
                TextColumn::make('total_price')->label('Total')->formatStateUsing(fn ($state) => 'Rp '.number_format((float) $state, 0, ',', '.'))->sortable(),
                TextColumn::make('created_at')->label('Waktu')->dateTime('d M Y H:i')->sortable(),
            ])
            ->filters([
                SelectFilter::make('customer_status')->label('Status')->options([
                    'Baru' => 'Baru', 'Pre-Order' => 'Pre-Order', 'Diproses' => 'Diproses',
                    'Menunggu Kurir' => 'Menunggu Kurir', 'Kurir Menuju Toko' => 'Kurir Menuju Toko',
                    'Sedang Diantar' => 'Sedang Diantar', 'Selesai' => 'Selesai', 'Dibatalkan' => 'Dibatalkan',
                ]),
                TernaryFilter::make('is_preorder')->label('Pesanan Pre-Order'),
                SelectFilter::make('store_id')->label('Mitra Dapur')->relationship('store', 'name'),
            ])
            ->recordActions([
                EditAction::make(),
            ])
            ->toolbarActions([
                BulkActionGroup::make([
                    DeleteBulkAction::make(),
                ]),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListOrders::route('/'),
            'create' => CreateOrder::route('/create'),
            'edit' => EditOrder::route('/{record}/edit'),
        ];
    }
}
