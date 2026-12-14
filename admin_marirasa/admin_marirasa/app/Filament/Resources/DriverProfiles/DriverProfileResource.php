<?php

namespace App\Filament\Resources\DriverProfiles;

use App\Filament\Resources\DriverProfiles\Pages\CreateDriverProfile;
use App\Filament\Resources\DriverProfiles\Pages\EditDriverProfile;
use App\Filament\Resources\DriverProfiles\Pages\ListDriverProfiles;
use App\Models\AuditLog;
use App\Models\DriverProfile;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Actions\EditAction;
use Filament\Forms\Components\FileUpload;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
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

class DriverProfileResource extends Resource
{
    protected static ?string $model = DriverProfile::class;

    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-identification';

    protected static ?string $navigationLabel = 'Driver & Verifikasi KYC';

    protected static ?string $modelLabel = 'Profil Driver';

    protected static ?string $pluralModelLabel = 'Driver & KYC';

    protected static string|UnitEnum|null $navigationGroup = 'Pengguna & Verifikasi KYC';

    protected static ?int $navigationSort = 1;

    public static function getNavigationBadge(): ?string
    {
        $pending = DriverProfile::where('kyc_status', 'pending')->count();

        return $pending > 0 ? (string) $pending : null;
    }

    public static function getNavigationBadgeColor(): ?string
    {
        return 'warning';
    }

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            Select::make('user_id')->label('Akun Pengguna')->relationship('user', 'name')->searchable()->preload()->required(),
            Select::make('vehicle_type')->label('Jenis Kendaraan')->options(['Motor' => 'Motor', 'Mobil' => 'Mobil', 'Sepeda' => 'Sepeda'])->required(),
            TextInput::make('vehicle_name')->label('Nama Kendaraan')->placeholder('Honda Vario 125'),
            TextInput::make('plate_number')->label('Nomor Plat')->required(),
            TextInput::make('service_area')->label('Area Layanan')->default('Banjarbaru & Sekitarnya'),
            TextInput::make('ktp_number')->label('Nomor KTP (NIK)'),
            Select::make('kyc_status')->label('Status KYC')->options([
                'pending' => 'Menunggu Verifikasi',
                'verified' => 'Terverifikasi',
                'rejected' => 'Ditolak',
            ])->required(),
            Textarea::make('kyc_notes')->label('Catatan Verifikasi KYC')->columnSpanFull(),
            FileUpload::make('ktp_photo_path')->label('Foto KTP')->image()->disk('public')->directory('kyc/ktp'),
            FileUpload::make('sim_photo_path')->label('Foto SIM')->image()->disk('public')->directory('kyc/sim'),
            Toggle::make('is_online')->label('Status Online'),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('user.name')->label('Nama Driver')->weight('bold')->searchable(),
                TextColumn::make('user.phone')->label('Telepon')->searchable(),
                TextColumn::make('vehicle_name')->label('Kendaraan')->description(fn (DriverProfile $record) => "{$record->vehicle_type} • {$record->plate_number}"),
                TextColumn::make('ktp_number')->label('NIK KTP')->placeholder('-'),
                TextColumn::make('kyc_status')->label('KYC')->badge()->color(fn (string $state) => match ($state) {
                    'verified' => 'success',
                    'pending' => 'warning',
                    'rejected' => 'danger',
                    default => 'gray',
                }),
                IconColumn::make('is_online')->label('Online')->boolean(),
                TextColumn::make('total_deliveries')->label('Trip')->sortable(),
                TextColumn::make('rating')->label('Rating')->formatStateUsing(fn ($state) => '⭁E'.number_format((float) $state, 1)),
            ])
            ->filters([
                SelectFilter::make('kyc_status')->label('Status KYC')->options([
                    'pending' => 'Menunggu Verifikasi',
                    'verified' => 'Terverifikasi',
                    'rejected' => 'Ditolak',
                ]),
            ])
            ->recordActions([
                Action::make('approve_kyc')
                    ->label('Verifikasi')
                    ->icon('heroicon-o-check-badge')
                    ->color('success')
                    ->requiresConfirmation()
                    ->visible(fn (DriverProfile $record) => $record->kyc_status !== 'verified')
                    ->action(function (DriverProfile $record): void {
                        $record->update(['kyc_status' => 'verified', 'verified_at' => now(), 'verified_by' => auth()->id(), 'kyc_notes' => 'Disetujui admin']);
                        $record->user()->update(['kyc_status' => 'verified']);
                        AuditLog::record('kyc.approved', $record);
                        Notification::make()->title("KYC {$record->user->name} disetujui")->success()->send();
                    }),
                Action::make('reject_kyc')
                    ->label('Tolak')
                    ->icon('heroicon-o-x-circle')
                    ->color('danger')
                    ->visible(fn (DriverProfile $record) => $record->kyc_status !== 'rejected')
                    ->schema([
                        Textarea::make('kyc_notes')->label('Alasan Penolakan')->required(),
                    ])
                    ->action(function (DriverProfile $record, array $data): void {
                        $record->update(['kyc_status' => 'rejected', 'is_online' => false, 'kyc_notes' => $data['kyc_notes']]);
                        $record->user()->update(['kyc_status' => 'rejected']);
                        AuditLog::record('kyc.rejected', $record, [], $data);
                        Notification::make()->title("KYC {$record->user->name} ditolak")->warning()->send();
                    }),
                EditAction::make(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListDriverProfiles::route('/'),
            'create' => CreateDriverProfile::route('/create'),
            'edit' => EditDriverProfile::route('/{record}/edit'),
        ];
    }
}
