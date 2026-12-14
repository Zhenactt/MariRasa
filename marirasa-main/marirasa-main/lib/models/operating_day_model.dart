class OperatingDayModel {
  final String day;
  final bool isOpen;
  final String openTime;
  final String closeTime;

  const OperatingDayModel({
    required this.day,
    required this.isOpen,
    required this.openTime,
    required this.closeTime,
  });

  OperatingDayModel copyWith({
    bool? isOpen,
    String? openTime,
    String? closeTime,
  }) => OperatingDayModel(
    day: day,
    isOpen: isOpen ?? this.isOpen,
    openTime: openTime ?? this.openTime,
    closeTime: closeTime ?? this.closeTime,
  );
}
