import 'store_configuration.dart';

abstract interface class StoreConfigurationRepository {
  Future<StoreConfiguration?> load();
  Future<void> create(StoreConfiguration configuration);
}
