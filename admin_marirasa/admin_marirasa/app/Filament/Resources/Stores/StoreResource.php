<?php

namespace App\Filament\Resources\Stores;

use App\Filament\Resources\Stores\Pages\CreateStore;
use App\Filament\Resources\Stores\Pages\EditStore;
use App\Filament\Resources\Stores\Pages\ListStores;
use App\Models\AuditLog;
use App\Models\Store;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;
use UnitEnum;

class StoreResource extends Resource
{
    protected static ?string $model = Store::class;

    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-building-storefront';

    protected static ?string $navigationLabel = 'Mitra Dapur / Toko';

    protected static ?string $modelLabel = 'Toko Mitra';

    protected static ?string $pluralModelLabel = 'Toko Mitra';

    protected static string|UnitEnum|null $navigationGroup = 'Katalog & Mitra';

    protected static ?int $navigationSort = 1;

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('name')->label('Nama Toko')->required(),
            TextInput::make('code')->label('Kode Toko')->unique(ignoreRecord: true),
            Select::make('seller_id')->label('Pemilik Mitra')->relationship('seller', 'name')->searchable()->preload(),
            Select::make('category_id')->label('Kategori')->relationship('category', 'name', fn ($q) => $q->where('kind', 'store'))->preload(),
            TextInput::make('subtitle')->label('Subjudul')->columnSpanFull(),
            Textarea::make('description')->label('Deskripsi')->columnSpanFull(),
            Textarea::make('address')->label('Alamat')->columnSpanFull(),
            TextInput::make('phone')->label('Telepon')->tel(),
            TextInput::make('email')->label('Email')->email(),
            TextInput::make('price_range')->label('Rentang Harga')->default('20-50rb'),
            TextInput::make('distance_km')->label('Jarak (km)')->numeric()->default(1.5),
            TextInput::make('delivery_time_minutes')->label('Estimasi (Menit)')->numeric()->default(15),
            TextInput::make('image_path')->label('Gambar / Aset')->placeholder('assets/images/resto_banner.png'),
            Toggle::make('is_verified')->label('Lolos Verifikasi KYC'),
            Toggle::make('is_open')->label('Sedang Buka')->default(true),
            Toggle::make('is_halal_certified')->label('Sertifikat Halal')->default(true),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('name')->label('Nama Toko')->weight('bold')->searchable()->sortable(),
                TextColumn::make('seller.name')->label('Pemilik')->searchable(),
                TextColumn::make('category.name')->label('Kategori')->badge(),
                TextColumn::make('rating')->label('Rating')->formatStateUsing(fn ($state) => '⭁E'.number_format((float) $state, 1)),
                IconColumn::make('is_verified')->label('Verifikasi')->boolean(),
                IconColumn::make('is_open')->label('Buka')->boolean(),
                IconColumn::make('is_halal_certified')->label('Halal')->boolean(),
            ])
            ->filters([
                TernaryFilter::make('is_verified')->label('Status Verifikasi'),
                TernaryFilter::make('is_open')->label('Status Buka'),
            ])
            ->recordActions([
                Action::make('verify')
                    ->label('Verifikasi')
                    ->icon('heroicon-o-check-badge')
                    ->color('success')
                    ->visible(fn (Store $record) => ! $record->is_verified)
                    ->action(function (Store $record): void {
                        $record->update(['is_verified' => true]);
                        $record->seller?->update(['kyc_status' => 'verified']);
                        AuditLog::record('store.verified', $record);
                        Notification::make()->title("Toko {$record->name} diverifikasi")->success()->send();
                    }),
                EditAction::make(),
            ])
            ->toolbarActions([
                BulkActionGroup::make([DeleteBulkAction::make()]),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListStores::route('/'),
            'create' => CreateStore::route('/create'),
            'edit' => EditStore::route('/{record}/edit'),
        ];
    }
}
