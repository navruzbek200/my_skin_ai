class AiSkinScore {
  final String key;
  final String label;
  final double score;

  const AiSkinScore({
    required this.key,
    required this.label,
    required this.score,
  });

  factory AiSkinScore.fromEntry(String key, Map<String, dynamic> data) {
    final score = data['score'];
    if (score is! num || !score.isFinite) {
      throw const FormatException('Invalid skin score');
    }
    return AiSkinScore(
      key: key,
      label: data['label'] as String? ?? key,
      score: score.toDouble(),
    );
  }
}

class AiSkinAnalysisResult {
  final bool faceDetected;
  final List<AiSkinScore> scores;

  const AiSkinAnalysisResult({
    required this.faceDetected,
    required this.scores,
  });

  factory AiSkinAnalysisResult.fromJson(Map<String, dynamic> json) {
    final faceDetected = json['face_detected'] as bool;
    if (!faceDetected) {
      return const AiSkinAnalysisResult(faceDetected: false, scores: []);
    }
    final scoresMap = json['scores'];
    if (scoresMap is! Map<String, dynamic> || scoresMap.isEmpty) {
      throw const FormatException('Skin scores are missing');
    }
    final scores = scoresMap.entries
        .map(
          (e) => AiSkinScore.fromEntry(e.key, e.value as Map<String, dynamic>),
        )
        .toList();
    return AiSkinAnalysisResult(faceDetected: true, scores: scores);
  }
}
