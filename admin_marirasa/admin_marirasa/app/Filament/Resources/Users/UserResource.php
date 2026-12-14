<?php

namespace App\Filament\Resources\Users;

use App\Filament\Resources\Users\Pages\CreateUser;
use App\Filament\Resources\Users\Pages\EditUser;
use App\Filament\Resources\Users\Pages\ListUsers;
use App\Models\AuditLog;
use App\Models\User;
use App\Models\Wallet;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use UnitEnum;

class UserResource extends Resource
{
    protected static ?string $model = User::class;

    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-users';

    protected static ?string $navigationLabel = 'Pengguna (RBAC 4 Peran)';

    protected static ?string $modelLabel = 'Pengguna';

    protected static ?string $pluralModelLabel = 'Pengguna';

    protected static string|UnitEnum|null $navigationGroup = 'Pengguna & Verifikasi KYC';

    protected static ?int $navigationSort = 2;

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('name')->label('Nama Lengkap')->required(),
            TextInput::make('email')->label('Email')->email()->required()->unique(ignoreRecord: true),
            TextInput::make('phone')->label('Telepon')->tel(),
            Select::make('role')->label('Peran Utama (RBAC)')->options(User::ROLES)->required()->default('customer'),
            Select::make('kyc_status')->label('Status KYC')->options([
                'none' => 'Tidak Perlu', 'pending' => 'Menunggu', 'verified' => 'Terverifikasi', 'rejected' => 'Ditolak',
            ])->default('none'),
            TextInput::make('owner_name')->label('Nama Pemilik (Mitra)'),
            TextInput::make('password')->label('Kata Sandi')->password()
                ->dehydrated(fn ($state) => filled($state))
                ->required(fn ($livewire) => $livewire instanceof CreateUser),
            Toggle::make('is_active')->label('Akun Aktif')->default(true),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('name')->label('Nama')->weight('bold')->searchable()->sortable(),
                TextColumn::make('email')->label('Email')->searchable(),
                TextColumn::make('phone')->label('Telepon')->searchable(),
                TextColumn::make('role')->label('Peran')->badge()->color(fn (string $state) => match ($state) {
                    'admin' => 'danger', 'seller' => 'warning', 'driver' => 'info', 'customer' => 'success', default => 'gray',
                })->formatStateUsing(fn (string $state) => User::ROLES[$state] ?? $state),
                TextColumn::make('kyc_status')->label('KYC')->badge()->color(fn (string $state) => match ($state) {
                    'verified' => 'success', 'pending' => 'warning', 'rejected' => 'danger', default => 'gray',
                }),
                TextColumn::make('wallet.balance')->label('Saldo')->formatStateUsing(fn ($state) => 'Rp '.number_format((float) $state, 0, ',', '.')),
                IconColumn::make('is_active')->label('Aktif')->boolean(),
            ])
            ->filters([
                SelectFilter::make('role')->label('Peran')->options(User::ROLES),
                SelectFilter::make('kyc_status')->label('Status KYC')->options([
                    'pending' => 'Menunggu', 'verified' => 'Terverifikasi', 'rejected' => 'Ditolak',
                ]),
            ])
            ->recordActions([
                Action::make('topup_wallet')
                    ->label('Isi Saldo')
                    ->icon('heroicon-o-plus-circle')
                    ->color('success')
                    ->schema([
                        TextInput::make('amount')->label('Nominal Top Up (Rp)')->numeric()->prefix('Rp')->minValue(1000)->required(),
                        TextInput::make('description')->label('Keterangan')->default('Top up saldo oleh Admin'),
                    ])
                    ->action(function (User $record, array $data): void {
                        $wallet = Wallet::firstOrCreate(['user_id' => $record->id]);
                        $wallet->applyTransaction('topup', (float) $data['amount'], $data['description'] ?: 'Top up saldo oleh Admin');
                        AuditLog::record('wallet.admin_topup', $wallet, [], ['amount' => (float) $data['amount']]);
                        Notification::make()->title("Saldo {$record->name} bertambah Rp ".number_format((float) $data['amount'], 0, ',', '.'))->success()->send();
                    }),
                EditAction::make(),
            ])
            ->toolbarActions([BulkActionGroup::make([DeleteBulkAction::make()])]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListUsers::route('/'),
            'create' => CreateUser::route('/create'),
            'edit' => EditUser::route('/{record}/edit'),
        ];
    }
}
