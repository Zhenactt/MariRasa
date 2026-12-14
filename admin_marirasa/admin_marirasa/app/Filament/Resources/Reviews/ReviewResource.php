<?php

namespace App\Filament\Resources\Reviews;

use App\Filament\Resources\Reviews\Pages\CreateReview;
use App\Filament\Resources\Reviews\Pages\EditReview;
use App\Filament\Resources\Reviews\Pages\ListReviews;
use App\Models\AuditLog;
use App\Models\Review;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;
use UnitEnum;

class ReviewResource extends Resource
{
    protected static ?string $model = Review::class;

    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-star';

    protected static ?string $navigationLabel = 'Ulasan & Rating';

    protected static ?string $modelLabel = 'Ulasan';

    protected static ?string $pluralModelLabel = 'Ulasan & Rating';

    protected static string|UnitEnum|null $navigationGroup = 'Moderasi & Audit';

    protected static ?int $navigationSort = 1;

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('store_rating')->label('Rating Toko (1-5)')->numeric(),
            TextInput::make('driver_rating')->label('Rating Driver (1-5)')->numeric(),
            Textarea::make('comment')->label('Komentar')->columnSpanFull(),
            Toggle::make('is_hidden')->label('Disembunyikan (Moderasi)'),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('created_at', 'desc')
            ->columns([
                TextColumn::make('order.order_number')->label('No. Pesanan')->searchable(),
                TextColumn::make('customer.name')->label('Pembeli')->searchable(),
                TextColumn::make('store.name')->label('Mitra'),
                TextColumn::make('store_rating')->label('Toko')->formatStateUsing(fn ($state) => $state ? "⭁E{$state}" : '-'),
                TextColumn::make('driver_rating')->label('Driver')->formatStateUsing(fn ($state) => $state ? "⭁E{$state}" : '-'),
                TextColumn::make('comment')->label('Komentar')->limit(45),
                IconColumn::make('is_hidden')->label('Tersembunyi')->boolean()->trueColor('danger')->falseColor('gray'),
            ])
            ->filters([
                TernaryFilter::make('is_hidden')->label('Status Moderasi'),
            ])
            ->recordActions([
                Action::make('toggle_hide')
                    ->label(fn (Review $record) => $record->is_hidden ? 'Tampilkan' : 'Sembunyikan')
                    ->icon('heroicon-o-eye-slash')
                    ->color(fn (Review $record) => $record->is_hidden ? 'success' : 'warning')
                    ->action(function (Review $record): void {
                        $record->update(['is_hidden' => ! $record->is_hidden, 'moderated_by' => auth()->id()]);
                        AuditLog::record($record->is_hidden ? 'review.hidden' : 'review.restored', $record);
                    }),
                EditAction::make(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListReviews::route('/'),
            'create' => CreateReview::route('/create'),
            'edit' => EditReview::route('/{record}/edit'),
        ];
    }
}
