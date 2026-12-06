import '../../../core/network/api_client.dart';
import '../domain/official_source.dart';

class OfficialSourcesRepository {
  const OfficialSourcesRepository(this._api);

  final ApiClient _api;

  Future<List<OfficialSource>> getSources() async {
    final envelope = await _api.getPublicJson('sources');
    if (envelope is! Map<String, Object?>) {
      throw const FormatException('The official source response is invalid.');
    }
    final rows = envelope['data'];
    if (rows is! List) {
      throw const FormatException('The official source list is invalid.');
    }
    return rows
        .map((row) {
          if (row is! Map<String, Object?>) {
            throw const FormatException(
              'An official source record is invalid.',
            );
          }
          return OfficialSource.fromJson(row);
        })
        .toList(growable: false);
  }
}
