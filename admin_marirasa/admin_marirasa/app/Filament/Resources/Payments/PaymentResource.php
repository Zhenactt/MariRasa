<?php

namespace App\Filament\Resources\Payments;

use App\Filament\Resources\Payments\Pages\CreatePayment;
use App\Filament\Resources\Payments\Pages\EditPayment;
use App\Filament\Resources\Payments\Pages\ListPayments;
use App\Models\Payment;
use BackedEnum;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use UnitEnum;

class PaymentResource extends Resource
{
    protected static ?string $model = Payment::class;

    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-credit-card';

    protected static ?string $navigationLabel = 'Pembayaran (Gateway)';

    protected static ?string $modelLabel = 'Pembayaran';

    protected static ?string $pluralModelLabel = 'Pembayaran';

    protected static string|UnitEnum|null $navigationGroup = 'Keuangan & Payout';

    protected static ?int $navigationSort = 1;

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            Select::make('order_id')->label('Pesanan')->relationship('order', 'order_number')->searchable()->preload()->required(),
            TextInput::make('reference')->label('Referensi Transaksi')->required(),
            TextInput::make('method')->label('Metode')->required(),
            TextInput::make('provider')->label('Provider Gateway'),
            TextInput::make('amount')->label('Nominal (Rp)')->numeric()->prefix('Rp')->required(),
            Select::make('status')->label('Status')->options([
                'pending' => 'Pending', 'paid' => 'Lunas', 'failed' => 'Gagal', 'refunded' => 'Refund', 'expired' => 'Kedaluwarsa',
            ])->required(),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('created_at', 'desc')
            ->columns([
                TextColumn::make('reference')->label('Referensi')->weight('bold')->searchable(),
                TextColumn::make('order.order_number')->label('No. Pesanan')->searchable(),
                TextColumn::make('method')->label('Metode')->badge(),
                TextColumn::make('provider')->label('Gateway')->placeholder('Lokal/COD'),
                TextColumn::make('amount')->label('Nominal')->formatStateUsing(fn ($state) => 'Rp '.number_format((float) $state, 0, ',', '.'))->sortable(),
                TextColumn::make('status')->label('Status')->badge()->color(fn (string $state) => match ($state) {
                    'paid' => 'success', 'pending' => 'warning', 'refunded' => 'info', default => 'danger',
                }),
                TextColumn::make('paid_at')->label('Dibayar')->dateTime('d M Y H:i')->placeholder('-'),
            ])
            ->filters([
                SelectFilter::make('status')->options(['pending' => 'Pending', 'paid' => 'Lunas', 'failed' => 'Gagal', 'refunded' => 'Refund']),
            ])
            ->recordActions([EditAction::make()]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListPayments::route('/'),
            'create' => CreatePayment::route('/create'),
            'edit' => EditPayment::route('/{record}/edit'),
        ];
    }
}
