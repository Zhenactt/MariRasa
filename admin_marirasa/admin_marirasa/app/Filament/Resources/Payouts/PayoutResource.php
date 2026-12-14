<?php

namespace App\Filament\Resources\Payouts;

use App\Filament\Resources\Payouts\Pages\CreatePayout;
use App\Filament\Resources\Payouts\Pages\EditPayout;
use App\Filament\Resources\Payouts\Pages\ListPayouts;
use App\Models\AuditLog;
use App\Models\Payout;
use App\Models\Wallet;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Support\Facades\DB;
use UnitEnum;

class PayoutResource extends Resource
{
    protected static ?string $model = Payout::class;

    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-banknotes';

    protected static ?string $navigationLabel = 'Penarikan Saldo (Payout)';

    protected static ?string $modelLabel = 'Payout';

    protected static ?string $pluralModelLabel = 'Payout Driver & Mitra';

    protected static string|UnitEnum|null $navigationGroup = 'Keuangan & Payout';

    protected static ?int $navigationSort = 2;

    public static function getNavigationBadge(): ?string
    {
        $pending = Payout::where('status', 'pending')->count();

        return $pending > 0 ? (string) $pending : null;
    }

    public static function getNavigationBadgeColor(): ?string
    {
        return 'warning';
    }

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('payout_number')->label('No. Payout')->required(),
            Select::make('user_id')->label('Penerima')->relationship('user', 'name')->searchable()->preload()->required(),
            Select::make('role')->label('Peran')->options(['driver' => 'Driver', 'seller' => 'Mitra Dapur'])->required(),
            TextInput::make('amount')->label('Nominal (Rp)')->numeric()->prefix('Rp')->required(),
            TextInput::make('method')->label('Bank / e-Wallet')->required(),
            TextInput::make('account_number')->label('No. Rekening / HP'),
            TextInput::make('account_name')->label('Nama Pemilik Rekening'),
            Select::make('status')->label('Status')->options([
                'pending' => 'Menunggu', 'approved' => 'Disetujui', 'paid' => 'Dicairkan', 'rejected' => 'Ditolak',
            ])->required(),
            TextInput::make('reference')->label('No. Referensi Transfer'),
            Textarea::make('notes')->label('Catatan')->columnSpanFull(),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('created_at', 'desc')
            ->columns([
                TextColumn::make('payout_number')->label('No. Payout')->weight('bold')->searchable(),
                TextColumn::make('user.name')->label('Penerima')->searchable(),
                TextColumn::make('role')->label('Peran')->badge()->color(fn (string $state) => $state === 'driver' ? 'info' : 'warning'),
                TextColumn::make('method')->label('Tujuan')->description(fn (Payout $record) => $record->account_number),
                TextColumn::make('amount')->label('Nominal')->formatStateUsing(fn ($state) => 'Rp '.number_format((float) $state, 0, ',', '.'))->sortable(),
                TextColumn::make('status')->label('Status')->badge()->color(fn (string $state) => match ($state) {
                    'paid' => 'success', 'approved' => 'info', 'pending' => 'warning', 'rejected' => 'danger', default => 'gray',
                }),
                TextColumn::make('created_at')->label('Diajukan')->dateTime('d M Y H:i'),
            ])
            ->filters([
                SelectFilter::make('status')->options(['pending' => 'Menunggu', 'approved' => 'Disetujui', 'paid' => 'Dicairkan', 'rejected' => 'Ditolak']),
            ])
            ->recordActions([
                Action::make('mark_paid')
                    ->label('Cairkan')
                    ->icon('heroicon-o-check-circle')
                    ->color('success')
                    ->visible(fn (Payout $record) => in_array($record->status, ['pending', 'approved']))
                    ->schema([
                        TextInput::make('reference')->label('No. Referensi Transfer')->required(),
                    ])
                    ->action(function (Payout $record, array $data): void {
                        $record->update([
                            'status' => 'paid',
                            'reference' => $data['reference'],
                            'processed_at' => now(),
                            'processed_by' => auth()->id(),
                        ]);
                        AuditLog::record('payout.paid', $record, [], $data);
                        Notification::make()->title("Payout {$record->payout_number} berhasil dicairkan")->success()->send();
                    }),
                Action::make('reject_payout')
                    ->label('Tolak & Refund')
                    ->icon('heroicon-o-x-circle')
                    ->color('danger')
                    ->visible(fn (Payout $record) => $record->status === 'pending')
                    ->schema([
                        Textarea::make('notes')->label('Alasan Penolakan')->required(),
                    ])
                    ->action(function (Payout $record, array $data): void {
                        DB::transaction(function () use ($record, $data): void {
                            $record->update(['status' => 'rejected', 'notes' => $data['notes'], 'processed_at' => now(), 'processed_by' => auth()->id()]);
                            $wallet = Wallet::firstOrCreate(['user_id' => $record->user_id]);
                            $wallet->applyTransaction('refund', (float) $record->amount, "Pengembalian payout ditolak {$record->payout_number}", $record);
                            AuditLog::record('payout.rejected', $record, [], $data);
                        });
                        Notification::make()->title("Payout ditolak & saldo dikembalikan")->warning()->send();
                    }),
                EditAction::make(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListPayouts::route('/'),
            'create' => CreatePayout::route('/create'),
            'edit' => EditPayout::route('/{record}/edit'),
        ];
    }
}
