/// Single-device store configuration. The persistent record is never used
/// to infer whether tax or fiscal authorization is enabled.
final class StoreConfiguration {
  StoreConfiguration({
    required this.id,
    required this.businessName,
    required this.countryPackId,
    required this.countryPackVersion,
    required this.currencyCode,
    required this.locale,
    required this.deviceId,
    required this.createdAtUtcMs,
    required this.updatedAtUtcMs,
    required this.rowVersion,
    this.currencyEpoch = 0,
  });

  final String id;
  final String businessName;
  final String countryPackId;
  final int countryPackVersion;
  final String currencyCode;
  final String locale;
  final String deviceId;
  final int createdAtUtcMs;
  final int updatedAtUtcMs;
  final int rowVersion;
  final int currencyEpoch;
}
