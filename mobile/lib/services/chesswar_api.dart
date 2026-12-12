import 'api_client.dart';

class ChessWarApi {
  final ApiClient client;

  static const _userFields =
      'id fullName username email avatarUrl role totalXp createdAt';
  static const _matchFields =
      'id outcome totalTime powerType difficulty xpEarned botModelVersion moveHistory createdAt username email';
  static const _savedGameFields =
      'id fen powerType kingLives difficulty moveHistory elapsedTime createdAt updatedAt';
  static const _puzzleFields =
      'id name difficulty diffLabel fen description sideToMove movesLimit source createdAt';
  static const _tipFields = 'id tip author createdAt';
  static const _leaderboardFields = 'username avatarUrl totalXp level';

  ChessWarApi({ApiClient? client}) : client = client ?? ApiClient();

  Future<List<Map<String, dynamic>>> myMatches() async => _mapList(
    (await client.graphQL(
      'query MyMatches { myMatches { $_matchFields } }',
    ))['myMatches'],
  );

  Future<List<Map<String, dynamic>>> adminMatches() async => _mapList(
    (await client.graphQL(
      'query AdminMatches(\$limit: Int!) { adminMatches(limit: \$limit) { $_matchFields } }',
      variables: {'limit': 100},
    ))['adminMatches'],
  );

  Future<List<Map<String, dynamic>>> auditLogs() async => _mapList(
    (await client.graphQL(
      'query AuditLogs { auditLogs { id actorUsername action targetType targetId details createdAt } }',
    ))['auditLogs'],
  );

  Future<Map<String, dynamic>> myStats() async => Map<String, dynamic>.from(
    (await client.graphQL(
          'query MyStats { myStats { totalMatches wins losses draws winRate averageSeconds powerUsage totalXp level } }',
        ))['myStats']
        as Map,
  );

  Future<Map<String, dynamic>> adminStats() async => Map<String, dynamic>.from(
    (await client.graphQL(
          'query AdminStats { adminStats { totalUsers totalMatches totalPuzzles totalTips } }',
        ))['adminStats']
        as Map,
  );

  Future<List<Map<String, dynamic>>> adminUsers() async => _mapList(
    (await client.graphQL(
      'query AdminUsers { adminUsers { $_userFields } }',
    ))['adminUsers'],
  );

  Future<Map<String, dynamic>> createAdminUser(
    Map<String, dynamic> user,
  ) async => Map<String, dynamic>.from(
    (await client.graphQL(
          'mutation CreateAdminUser(\$input: JSON!) { createAdminUser(input: \$input) { $_userFields } }',
          variables: {'input': user},
        ))['createAdminUser']
        as Map,
  );

  Future<Map<String, dynamic>> updateAdminUser(
    String id,
    Map<String, dynamic> user,
  ) async => Map<String, dynamic>.from(
    (await client.graphQL(
          'mutation UpdateAdminUser(\$id: ID!, \$input: JSON!) { updateAdminUser(userId: \$id, input: \$input) { $_userFields } }',
          variables: {'id': id, 'input': user},
        ))['updateAdminUser']
        as Map,
  );

  Future<void> deleteAdminUser(String id) async {
    await client.graphQL(
      r'mutation DeleteAdminUser($id: ID!) { deleteAdminUser(userId: $id) }',
      variables: {'id': id},
    );
  }

  Future<Map<String, dynamic>> createMatch(
    Map<String, dynamic> match,
  ) async => Map<String, dynamic>.from(
    (await client.graphQL(
          'mutation CreateMatch(\$input: JSON!) { createMatch(input: \$input) { $_matchFields } }',
          variables: {'input': match},
        ))['createMatch']
        as Map,
  );

  Future<Map<String, dynamic>?> savedGame() async {
    final result =
        (await client.graphQL(
          'query SavedGame { savedGame { $_savedGameFields } }',
        ))['savedGame'];
    return result is Map ? Map<String, dynamic>.from(result) : null;
  }

  Future<Map<String, dynamic>> saveGame(
    Map<String, dynamic> game,
  ) async => Map<String, dynamic>.from(
    (await client.graphQL(
          'mutation SaveGame(\$input: JSON!) { saveGame(input: \$input) { $_savedGameFields } }',
          variables: {'input': game},
        ))['saveGame']
        as Map,
  );

  Future<void> deleteSavedGame() async {
    await client.graphQL('mutation DeleteSavedGame { deleteSavedGame }');
  }

  Future<List<Map<String, dynamic>>> puzzles({
    String? difficulty,
  }) async => _mapList(
    (await client.graphQL(
      'query Puzzles(\$difficulty: String) { puzzles(difficulty: \$difficulty) { $_puzzleFields } }',
      authenticated: false,
      variables: {'difficulty': difficulty},
    ))['puzzles'],
  );

  Future<List<Map<String, dynamic>>> adminPuzzles() async => _mapList(
    (await client.graphQL(
      'query AdminPuzzles { adminPuzzles { $_puzzleFields solution } }',
    ))['adminPuzzles'],
  );

  Future<Map<String, dynamic>> createPuzzle(
    Map<String, dynamic> puzzle,
  ) async => Map<String, dynamic>.from(
    (await client.graphQL(
          'mutation CreatePuzzle(\$input: JSON!) { createPuzzle(input: \$input) { $_puzzleFields solution } }',
          variables: {'input': puzzle},
        ))['createPuzzle']
        as Map,
  );

  Future<Map<String, dynamic>> generatePuzzle({
    required String difficulty,
    required int movesLimit,
  }) async => Map<String, dynamic>.from(
    (await client.graphQL(
          r'mutation GeneratePuzzle($difficulty: String!, $movesLimit: Int!) { generatePuzzle(difficulty: $difficulty, movesLimit: $movesLimit) { name difficulty diffLabel fen description sideToMove solution movesLimit source } }',
          variables: {'difficulty': difficulty, 'movesLimit': movesLimit},
          timeout: const Duration(seconds: 105),
        ))['generatePuzzle']
        as Map,
  );

  Future<Map<String, dynamic>> updatePuzzle(
    String id,
    Map<String, dynamic> puzzle,
  ) async => Map<String, dynamic>.from(
    (await client.graphQL(
          'mutation UpdatePuzzle(\$id: ID!, \$input: JSON!) { updatePuzzle(puzzleId: \$id, input: \$input) { $_puzzleFields solution } }',
          variables: {'id': id, 'input': puzzle},
        ))['updatePuzzle']
        as Map,
  );

  Future<void> deletePuzzle(String id) async {
    await client.graphQL(
      r'mutation DeletePuzzle($id: ID!) { deletePuzzle(puzzleId: $id) }',
      variables: {'id': id},
    );
  }

  Future<Map<String, dynamic>> puzzle(
    String id,
  ) async => Map<String, dynamic>.from(
    (await client.graphQL(
          'query Puzzle(\$id: ID!) { puzzle(puzzleId: \$id) { $_puzzleFields } }',
          authenticated: false,
          variables: {'id': id},
        ))['puzzle']
        as Map,
  );

  Future<Map<String, dynamic>> recordPuzzleAttempt(
    String id, {
    required List<String> moves,
  }) async => Map<String, dynamic>.from(
    (await client.graphQL(
          r'mutation RecordPuzzleAttempt($id: ID!, $moves: [String!]!) { recordPuzzleAttempt(puzzleId: $id, moves: $moves) { correct solved responseMove } }',
          variables: {'id': id, 'moves': moves},
        ))['recordPuzzleAttempt']
        as Map,
  );

  Future<List<Map<String, dynamic>>> tips() async => _mapList(
    (await client.graphQL(
      'query Tips { tips { $_tipFields } }',
      authenticated: false,
    ))['tips'],
  );

  Future<Map<String, dynamic>> createTip(
    Map<String, dynamic> tip,
  ) async => Map<String, dynamic>.from(
    (await client.graphQL(
          'mutation CreateTip(\$input: JSON!) { createTip(input: \$input) { $_tipFields } }',
          variables: {'input': tip},
        ))['createTip']
        as Map,
  );

  Future<Map<String, dynamic>> updateTip(
    int id,
    Map<String, dynamic> tip,
  ) async => Map<String, dynamic>.from(
    (await client.graphQL(
          'mutation UpdateTip(\$id: Int!, \$input: JSON!) { updateTip(tipId: \$id, input: \$input) { $_tipFields } }',
          variables: {'id': id, 'input': tip},
        ))['updateTip']
        as Map,
  );

  Future<void> deleteTip(int id) async {
    await client.graphQL(
      r'mutation DeleteTip($id: Int!) { deleteTip(tipId: $id) }',
      variables: {'id': id},
    );
  }

  Future<List<Map<String, dynamic>>> leaderboard() async => _mapList(
    (await client.graphQL(
      'query Leaderboard(\$limit: Int!) { leaderboard(limit: \$limit) { $_leaderboardFields } }',
      authenticated: false,
      variables: {'limit': 20},
    ))['leaderboard'],
  );

  List<Map<String, dynamic>> _mapList(dynamic data) {
    if (data is! List) {
      throw const ApiException(
        502,
        'Respons daftar dari server tidak valid. Perbarui dan jalankan ulang backend.',
      );
    }
    return data
        .whereType<Map>()
        .map((value) => Map<String, dynamic>.from(value))
        .toList();
  }
}
