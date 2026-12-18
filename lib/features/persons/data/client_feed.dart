import '../../../core/api/api_client.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/constants.dart';

/// One read of the whole list: the raw API rows in the server's order, and
/// how many the server said there are.
typedef ClientPull = ({List<Map<String, dynamic>> rows, int total});

/// The two questions the sync asks the server about the signed-in rep's own
/// clients. Whose clients they are comes from the token.
class ClientFeed {
  const ClientFeed(this._api);

  final ApiClient _api;

  static const _syncState = '${AppConstants.persons}/sync-state';

  /// The list's current version, or null on a server without the endpoint.
  ///
  /// An older server answers 405 rather than 404: it knows the address only
  /// as `PATCH /persons/{id}`.
  Future<String?> version() async {
    try {
      return (await _api.get(_syncState)).dataMap['version'] as String?;
    } on ApiFailure catch (failure) {
      if (failure.status == 404 || failure.status == 405) return null;
      rethrow;
    }
  }

  /// Every page of My Clients, or null when the total moved between pages
  /// and the rows therefore belong to two different lists.
  Future<ClientPull?> pull(int pageSize) async {
    final rows = <Map<String, dynamic>>[];
    int? total;
    var lastPage = 1;

    for (var page = 1; page <= lastPage; page++) {
      final envelope = await _api.get(
        AppConstants.persons,
        query: {'mine': 1, 'page': page, 'per_page': pageSize},
      );
      final meta = envelope.meta ?? const {};
      final pageTotal = (meta['total'] as num?)?.toInt() ?? 0;

      if (total != null && total != pageTotal) return null;

      total = pageTotal;
      lastPage = (meta['last_page'] as num?)?.toInt() ?? 1;
      rows.addAll(envelope.dataList);
    }

    return (rows: rows, total: total ?? 0);
  }
}
