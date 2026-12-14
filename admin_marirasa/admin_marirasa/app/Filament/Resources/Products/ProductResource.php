<?php

namespace App\Filament\Resources\Products;

use App\Filament\Resources\Products\Pages\CreateProduct;
use App\Filament\Resources\Products\Pages\EditProduct;
use App\Filament\Resources\Products\Pages\ListProducts;
use App\Models\AuditLog;
use App\Models\Product;
use BackedEnum;
use Filament\Actions\Action;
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

class ProductResource extends Resource
{
    protected static ?string $model = Product::class;

    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-cake';

    protected static ?string $navigationLabel = 'Menu & Produk';

    protected static ?string $modelLabel = 'Menu / Produk';

    protected static ?string $pluralModelLabel = 'Menu & Produk';

    protected static string|UnitEnum|null $navigationGroup = 'Katalog & Mitra';

    protected static ?int $navigationSort = 2;

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('name')->label('Nama Menu')->required(),
            Select::make('store_id')->label('Toko Mitra')->relationship('store', 'name')->searchable()->preload()->required(),
            Select::make('category_id')->label('Kategori')->relationship('category', 'name', fn ($q) => $q->where('kind', 'product'))->preload(),
            TextInput::make('price')->label('Harga (Rp)')->numeric()->prefix('Rp')->required(),
            TextInput::make('original_price')->label('Harga Coret (Rp)')->numeric()->prefix('Rp'),
            TextInput::make('stock')->label('Stok')->numeric()->default(10)->required(),
            TextInput::make('preorder_eta')->label('Estimasi PO')->default('Ready'),
            TextInput::make('image_path')->label('Gambar / Aset')->placeholder('assets/images/ayam_ketumbar.png'),
            Textarea::make('description')->label('Deskripsi')->columnSpanFull(),
            Toggle::make('is_available')->label('Tersedia')->default(true),
            Toggle::make('is_preorder')->label('Pre-Order (PO)'),
            Toggle::make('is_favorite')->label('Favorit'),
            Toggle::make('is_flagged')->label('Ditandai Moderasi (Sembunyikan)'),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('name')->label('Nama Menu')->weight('bold')->searchable()->sortable(),
                TextColumn::make('store.name')->label('Mitra')->searchable(),
                TextColumn::make('category.name')->label('Kategori')->badge(),
                TextColumn::make('price')->label('Harga')->formatStateUsing(fn ($state) => 'Rp '.number_format((float) $state, 0, ',', '.'))->sortable(),
                TextColumn::make('stock')->label('Stok')->sortable(),
                IconColumn::make('is_preorder')->label('PO')->boolean(),
                IconColumn::make('is_available')->label('Aktif')->boolean(),
                IconColumn::make('is_flagged')->label('Moderasi')->boolean()->trueColor('danger')->falseColor('gray'),
            ])
            ->filters([
                SelectFilter::make('store_id')->label('Toko')->relationship('store', 'name'),
                TernaryFilter::make('is_preorder')->label('Pre-Order'),
                TernaryFilter::make('is_flagged')->label('Ditandai Moderasi'),
            ])
            ->recordActions([
                Action::make('toggle_flag')
                    ->label(fn (Product $record) => $record->is_flagged ? 'Pulihkan' : 'Tandai')
                    ->icon('heroicon-o-flag')
                    ->color(fn (Product $record) => $record->is_flagged ? 'success' : 'danger')
                    ->action(function (Product $record): void {
                        $record->update(['is_flagged' => ! $record->is_flagged]);
                        AuditLog::record($record->is_flagged ? 'product.flagged' : 'product.unflagged', $record);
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
            'index' => ListProducts::route('/'),
            'create' => CreateProduct::route('/create'),
            'edit' => EditProduct::route('/{record}/edit'),
        ];
    }
}
