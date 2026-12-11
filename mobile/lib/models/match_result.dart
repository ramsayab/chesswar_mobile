enum MatchOutcome { win, loss, draw }

class MatchResult {
  final MatchOutcome outcome;
  final String reason;

  const MatchResult({required this.outcome, required this.reason});

  String get title => switch (outcome) {
    MatchOutcome.win => 'MENANG!',
    MatchOutcome.loss => 'KALAH',
    MatchOutcome.draw => 'REMIS',
  };
}
