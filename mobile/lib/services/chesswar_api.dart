import 'api_client.dart';

class ChessWarApi {
  final ApiClient client;

  ChessWarApi({ApiClient? client}) : client = client ?? ApiClient();

  Future<List<Map<String, dynamic>>> myMatches() async =>
      _mapList(await client.get('/matches/me'));

  Future<List<Map<String, dynamic>>> adminMatches() async =>
      _mapList(await client.get('/matches/admin'));

  Future<List<Map<String, dynamic>>> auditLogs() async =>
      _mapList(await client.get('/users/admin/audit'));

  Future<Map<String, dynamic>> myStats() async =>
      Map<String, dynamic>.from(await client.get('/users/me/stats') as Map);

  Future<List<Map<String, dynamic>>> adminUsers() async =>
      _mapList(await client.get('/users/admin'));

  Future<Map<String, dynamic>> createAdminUser(
    Map<String, dynamic> user,
  ) async => Map<String, dynamic>.from(
    await client.post('/users/admin', body: user) as Map,
  );

  Future<Map<String, dynamic>> updateAdminUser(
    String id,
    Map<String, dynamic> user,
  ) async => Map<String, dynamic>.from(
    await client.patch('/users/admin/$id', body: user) as Map,
  );

  Future<void> deleteAdminUser(String id) async =>
      client.delete('/users/admin/$id');

  Future<Map<String, dynamic>> createMatch(Map<String, dynamic> match) async =>
      Map<String, dynamic>.from(
        await client.post('/matches', body: match) as Map,
      );

  Future<Map<String, dynamic>> savedGame() async =>
      Map<String, dynamic>.from(await client.get('/saved-game') as Map);

  Future<Map<String, dynamic>> saveGame(Map<String, dynamic> game) async =>
      Map<String, dynamic>.from(
        await client.put('/saved-game', body: game) as Map,
      );

  Future<void> deleteSavedGame() async => client.delete('/saved-game');

  Future<List<Map<String, dynamic>>> puzzles({String? difficulty}) async {
    final query = difficulty == null ? '' : '?difficulty=$difficulty';
    return _mapList(await client.get('/puzzles$query', authenticated: false));
  }

  Future<List<Map<String, dynamic>>> adminPuzzles() async =>
      _mapList(await client.get('/puzzles/admin'));

  Future<Map<String, dynamic>> createPuzzle(
    Map<String, dynamic> puzzle,
  ) async => Map<String, dynamic>.from(
    await client.post('/puzzles', body: puzzle) as Map,
  );

  Future<Map<String, dynamic>> generatePuzzle({
    required String difficulty,
    required int movesLimit,
  }) async => Map<String, dynamic>.from(
    await client.post(
          '/puzzles/admin/generate',
          body: {'difficulty': difficulty, 'moves_limit': movesLimit},
          timeout: const Duration(seconds: 105),
        )
        as Map,
  );

  Future<Map<String, dynamic>> updatePuzzle(
    String id,
    Map<String, dynamic> puzzle,
  ) async => Map<String, dynamic>.from(
    await client.patch('/puzzles/$id', body: puzzle) as Map,
  );

  Future<void> deletePuzzle(String id) async => client.delete('/puzzles/$id');

  Future<Map<String, dynamic>> puzzle(String id) async =>
      Map<String, dynamic>.from(
        await client.get('/puzzles/$id', authenticated: false) as Map,
      );

  Future<Map<String, dynamic>> recordPuzzleAttempt(
    String id, {
    required List<String> moves,
  }) async => Map<String, dynamic>.from(
    await client.post('/puzzles/$id/attempt', body: {'moves': moves}) as Map,
  );

  Future<List<Map<String, dynamic>>> tips() async =>
      _mapList(await client.get('/tips', authenticated: false));

  Future<Map<String, dynamic>> createTip(Map<String, dynamic> tip) async =>
      Map<String, dynamic>.from(await client.post('/tips', body: tip) as Map);

  Future<Map<String, dynamic>> updateTip(
    int id,
    Map<String, dynamic> tip,
  ) async => Map<String, dynamic>.from(
    await client.patch('/tips/$id', body: tip) as Map,
  );

  Future<void> deleteTip(int id) async => client.delete('/tips/$id');

  Future<List<Map<String, dynamic>>> leaderboard() async =>
      _mapList(await client.get('/users/leaderboard', authenticated: false));

  List<Map<String, dynamic>> _mapList(dynamic data) =>
      (data as List)
          .map((value) => Map<String, dynamic>.from(value as Map))
          .toList();
}
