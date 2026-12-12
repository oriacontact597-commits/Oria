class StartEntretienRequest {
  final String metierTitre;
  final String? metierTrackingId;
  final String eleveTrackingId;

  StartEntretienRequest({
    required this.metierTitre,
    this.metierTrackingId,
    required this.eleveTrackingId,
  });

  Map<String, dynamic> toJson() => {
        'metierTitre': metierTitre,
        'metierTrackingId': metierTrackingId,
        'eleveTrackingId': eleveTrackingId,
      };
}

class EntretienResponse {
  final String sessionId;
  final String metierTitre;
  final String? question;
  final int questionNumero;
  final int totalQuestions;
  final String statut;

  EntretienResponse({
    required this.sessionId,
    required this.metierTitre,
    this.question,
    required this.questionNumero,
    required this.totalQuestions,
    required this.statut,
  });

  factory EntretienResponse.fromJson(Map<String, dynamic> json) =>
      EntretienResponse(
        sessionId: json['sessionId'] ?? '',
        metierTitre: json['metierTitre'] ?? '',
        question: json['question'],
        questionNumero: json['questionNumero'] ?? 1,
        totalQuestions: json['totalQuestions'] ?? 5,
        statut: json['statut'] ?? 'EN_COURS',
      );
}

class ResultatEntretienResponse {
  final String sessionId;
  final String metierTitre;
  final double scoreFinal;
  final int nbQuestions;
  final String appreciation;
  final List<EchangeDTO> echanges;

  ResultatEntretienResponse({
    required this.sessionId,
    required this.metierTitre,
    required this.scoreFinal,
    required this.nbQuestions,
    required this.appreciation,
    required this.echanges,
  });

  factory ResultatEntretienResponse.fromJson(Map<String, dynamic> json) =>
      ResultatEntretienResponse(
        sessionId: json['sessionId'] ?? '',
        metierTitre: json['metierTitre'] ?? '',
        scoreFinal: (json['scoreFinal'] ?? 0).toDouble(),
        nbQuestions: json['nbQuestions'] ?? 0,
        appreciation: json['appreciation'] ?? '',
        echanges: (json['echanges'] as List<dynamic>?)
                ?.map((e) => EchangeDTO.fromJson(e))
                .toList() ??
            [],
      );
}

class EchangeDTO {
  final int numero;
  final String question;
  final String reponse;
  final String evaluation;
  final double score;

  EchangeDTO({
    required this.numero,
    required this.question,
    required this.reponse,
    required this.evaluation,
    required this.score,
  });

  factory EchangeDTO.fromJson(Map<String, dynamic> json) => EchangeDTO(
        numero: json['numero'] ?? 0,
        question: json['question'] ?? '',
        reponse: json['reponse'] ?? '',
        evaluation: json['evaluation'] ?? '',
        score: (json['score'] ?? 0).toDouble(),
      );
}
