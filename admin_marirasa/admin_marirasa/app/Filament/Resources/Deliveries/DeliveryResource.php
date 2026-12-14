<?php

namespace App\Filament\Resources\Deliveries;

use App\Filament\Resources\Deliveries\Pages\CreateDelivery;
use App\Filament\Resources\Deliveries\Pages\EditDelivery;
use App\Filament\Resources\Deliveries\Pages\ListDeliveries;
use App\Models\AuditLog;
use App\Models\Delivery;
use App\Models\User;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Actions\EditAction;
use Filament\Forms\Components\FileUpload;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use UnitEnum;

class DeliveryResource extends Resource
{
    protected static ?string $model = Delivery::class;

    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-truck';

    protected static ?string $navigationLabel = 'Pengantaran & Dispatch';

    protected static ?string $modelLabel = 'Pengantaran';

    protected static ?string $pluralModelLabel = 'Pengantaran';

    protected static string|UnitEnum|null $navigationGroup = 'Transaksi & Operasional';

    protected static ?int $navigationSort = 2;

    public static function getNavigationBadge(): ?string
    {
        $waiting = Delivery::where('status', 'Menunggu Kurir')->count();

        return $waiting > 0 ? (string) $waiting : null;
    }

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            Select::make('order_id')->label('Pesanan')->relationship('order', 'order_number')->searchable()->preload()->required(),
            Select::make('driver_id')->label('Driver Ditugaskan')
                ->options(fn () => User::whereHas('driverProfile', fn ($q) => $q->where('kyc_status', 'verified'))->pluck('name', 'id'))
                ->searchable(),
            Select::make('status')->label('Status Pengantaran')->options(array_combine(Delivery::STATUSES, Delivery::STATUSES))->required(),
            TextInput::make('distance_km')->label('Jarak (km)')->numeric(),
            TextInput::make('delivery_fee')->label('Ongkir (Rp)')->numeric()->prefix('Rp'),
            TextInput::make('driver_earning')->label('Pendapatan Driver (Rp)')->numeric()->prefix('Rp'),
            TextInput::make('cod_amount')->label('Tagihan COD (Rp)')->numeric()->prefix('Rp')->default(0),
            Textarea::make('pickup_address')->label('Alamat Jemput (Mitra)')->columnSpanFull(),
            Textarea::make('dropoff_address')->label('Alamat Antar (Pembeli)')->columnSpanFull(),
            TextInput::make('delivery_note')->label('Catatan Pengantaran')->columnSpanFull(),
            FileUpload::make('proof_photo_path')->label('Bukti Foto Pengantaran')->image()->disk('public')->directory('deliveries'),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('created_at', 'desc')
            ->columns([
                TextColumn::make('order.order_number')->label('No. Pesanan')->weight('bold')->searchable(),
                TextColumn::make('order.store.name')->label('Mitra')->searchable(),
                TextColumn::make('driver.name')->label('Driver')->placeholder('Menunggu kurir'),
                TextColumn::make('status')->label('Status')->badge()->color(fn (string $state) => match ($state) {
                    'Menunggu Kurir' => 'warning',
                    'Menuju Toko', 'Sedang Diantar' => 'info',
                    'Selesai' => 'success',
                    'Dibatalkan' => 'danger',
                    default => 'gray',
                }),
                TextColumn::make('distance_km')->label('Jarak')->suffix(' km'),
                TextColumn::make('driver_earning')->label('Ongkir')->formatStateUsing(fn ($state) => 'Rp '.number_format((float) $state, 0, ',', '.')),
                TextColumn::make('cod_amount')->label('COD')->formatStateUsing(fn ($state) => (float) $state > 0 ? 'Rp '.number_format((float) $state, 0, ',', '.') : '-'),
                TextColumn::make('tracking_points_count')->counts('trackingPoints')->label('Titik GPS'),
                TextColumn::make('assigned_at')->label('Diambil')->since()->placeholder('-'),
            ])
            ->filters([
                SelectFilter::make('status')->options(array_combine(Delivery::STATUSES, Delivery::STATUSES)),
            ])
            ->recordActions([
                Action::make('dispatch')
                    ->label('Tugaskan Driver')
                    ->icon('heroicon-o-paper-airplane')
                    ->color('info')
                    ->visible(fn (Delivery $record) => $record->status === 'Menunggu Kurir')
                    ->schema([
                        Select::make('driver_id')->label('Pilih Driver Aktif & Terverifikasi')
                            ->options(fn () => User::whereHas('driverProfile', fn ($q) => $q->where('kyc_status', 'verified'))->pluck('name', 'id'))
                            ->required()->searchable(),
                    ])
                    ->action(function (Delivery $record, array $data): void {
                        $record->update(['driver_id' => $data['driver_id'], 'status' => 'Menuju Toko', 'assigned_at' => now()]);
                        $record->order()->update(['driver_id' => $data['driver_id'], 'customer_status' => 'Kurir Menuju Toko', 'locked_at' => now()]);
                        AuditLog::record('delivery.admin_dispatch', $record, [], ['driver_id' => $data['driver_id']]);
                        Notification::make()->title('Driver berhasil ditugaskan')->success()->send();
                    }),
                EditAction::make(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListDeliveries::route('/'),
            'create' => CreateDelivery::route('/create'),
            'edit' => EditDelivery::route('/{record}/edit'),
        ];
    }
}
