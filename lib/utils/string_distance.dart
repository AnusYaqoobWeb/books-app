/// Lightweight string distance utility for typo detection.
class StringDistance {
  StringDistance._();

  /// Levenshtein edit distance between [a] and [b].
  static int levenshtein(String a, String b) {
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    final aLen = a.length;
    final bLen = b.length;
    final dp = List.generate(aLen + 1, (i) => List<int>.filled(bLen + 1, 0));

    for (var i = 0; i <= aLen; i++) {
      dp[i][0] = i;
    }
    for (var j = 0; j <= bLen; j++) {
      dp[0][j] = j;
    }

    for (var i = 1; i <= aLen; i++) {
      for (var j = 1; j <= bLen; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        dp[i][j] = [
          dp[i - 1][j] + 1,
          dp[i][j - 1] + 1,
          dp[i - 1][j - 1] + cost,
        ].reduce((a, b) => a < b ? a : b);
      }
    }

    return dp[aLen][bLen];
  }

  /// Finds the best correction for [query] from [candidates].
  /// Returns null if the best match is too distant (more than max(2, query.length/3)).
  static String? bestMatch(String query, List<String> candidates) {
    if (query.isEmpty || candidates.isEmpty) return null;

    final qLower = query.toLowerCase();
    final maxDist = (query.length / 3).ceil().clamp(2, 4);

    String? best;
    var bestDist = maxDist + 1;

    for (final candidate in candidates) {
      final dist = levenshtein(qLower, candidate.toLowerCase());
      if (dist < bestDist) {
        bestDist = dist;
        best = candidate;
      }
    }

    return bestDist <= maxDist ? best : null;
  }
}
