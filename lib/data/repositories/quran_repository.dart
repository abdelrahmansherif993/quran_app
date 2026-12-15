import '../datasources/quran_asset_datasource.dart';
import '../models/quran_data.dart';

class QuranRepository {
  QuranRepository(this._dataSource);
  final QuranAssetDataSource _dataSource;

  Future<QuranData>? _cache;

  /// Loads (once) and returns the full Quran from the bundled asset.
  Future<QuranData> getQuran() => _cache ??= _dataSource.load();
}
