<?php

namespace App\Filament\Resources\ChatMessages;

use App\Filament\Resources\ChatMessages\Pages\ListChatMessages;
use App\Models\AuditLog;
use App\Models\ChatMessage;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;
use UnitEnum;

class ChatMessageResource extends Resource
{
    protected static ?string $model = ChatMessage::class;

    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-chat-bubble-left-right';

    protected static ?string $navigationLabel = 'Moderasi Chat';

    protected static ?string $modelLabel = 'Pesan Chat';

    protected static ?string $pluralModelLabel = 'Moderasi Chat';

    protected static string|UnitEnum|null $navigationGroup = 'Moderasi & Audit';

    protected static ?int $navigationSort = 2;

    public static function canCreate(): bool
    {
        return false;
    }

    public static function form(Schema $schema): Schema
    {
        return $schema->components([]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('created_at', 'desc')
            ->columns([
                TextColumn::make('order.order_number')->label('Pesanan')->searchable()->placeholder('-'),
                TextColumn::make('sender.name')->label('Pengirim')->searchable(),
                TextColumn::make('receiver.name')->label('Penerima')->searchable(),
                TextColumn::make('message')->label('Isi Pesan')->limit(60)->searchable(),
                IconColumn::make('is_flagged')->label('Ditandai')->boolean()->trueColor('danger')->falseColor('gray'),
                TextColumn::make('created_at')->label('Waktu')->dateTime('d M Y H:i'),
            ])
            ->filters([
                TernaryFilter::make('is_flagged')->label('Ditandai Moderasi'),
            ])
            ->recordActions([
                Action::make('flag')
                    ->label(fn (ChatMessage $record) => $record->is_flagged ? 'Pulihkan' : 'Tandai')
                    ->icon('heroicon-o-flag')
                    ->color(fn (ChatMessage $record) => $record->is_flagged ? 'success' : 'danger')
                    ->action(function (ChatMessage $record): void {
                        $record->update(['is_flagged' => ! $record->is_flagged]);
                        AuditLog::record($record->is_flagged ? 'chat.flagged' : 'chat.unflagged', $record);
                    }),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListChatMessages::route('/'),
        ];
    }
}
