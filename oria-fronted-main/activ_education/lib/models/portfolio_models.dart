class CompetenceResponse {
  final String trackingId;
  final String titre;
  final String? description;
  final String categorie;
  final int niveauEstime;
  final String? source;
  final bool estVisible;
  final String? createdAt;
  final String? updatedAt;

  CompetenceResponse({
    required this.trackingId,
    required this.titre,
    this.description,
    required this.categorie,
    required this.niveauEstime,
    this.source,
    required this.estVisible,
    this.createdAt,
    this.updatedAt,
  });

  factory CompetenceResponse.fromJson(Map<String, dynamic> json) =>
      CompetenceResponse(
        trackingId: json['trackingId'] ?? '',
        titre: json['titre'] ?? '',
        description: json['description'],
        categorie: json['categorie'] ?? '',
        niveauEstime: json['niveauEstime'] ?? 1,
        source: json['source'],
        estVisible: json['estVisible'] ?? true,
        createdAt: json['createdAt'],
        updatedAt: json['updatedAt'],
      );

  Map<String, dynamic> toJson() => {
        'titre': titre,
        'description': description,
        'categorie': categorie,
        'niveauEstime': niveauEstime,
        'source': source,
        'estVisible': estVisible,
      };
}

class AnalysePortfolioResponse {
  final Map<String, int> repartitionParCategorie;
  final int totalCompetences;
  final double scoreGlobal;
  final List<RecommandationMetier> metiersRecommandes;

  AnalysePortfolioResponse({
    required this.repartitionParCategorie,
    required this.totalCompetences,
    required this.scoreGlobal,
    required this.metiersRecommandes,
  });

  factory AnalysePortfolioResponse.fromJson(Map<String, dynamic> json) =>
      AnalysePortfolioResponse(
        repartitionParCategorie:
            Map<String, int>.from(json['repartitionParCategorie'] ?? {}),
        totalCompetences: json['totalCompetences'] ?? 0,
        scoreGlobal: (json['scoreGlobal'] ?? 0).toDouble(),
        metiersRecommandes: (json['metiersRecommandes'] as List<dynamic>?)
                ?.map((e) => RecommandationMetier.fromJson(e))
                .toList() ??
            [],
      );
}

class RecommandationMetier {
  final String nomMetier;
  final String trackingId;
  final double scoreCompatibilite;
  final int competencesAcquises;
  final int competencesRequises;
  final List<String> competencesManquantes;

  RecommandationMetier({
    required this.nomMetier,
    required this.trackingId,
    required this.scoreCompatibilite,
    required this.competencesAcquises,
    required this.competencesRequises,
    required this.competencesManquantes,
  });

  factory RecommandationMetier.fromJson(Map<String, dynamic> json) =>
      RecommandationMetier(
        nomMetier: json['nomMetier'] ?? '',
        trackingId: json['trackingId'] ?? '',
        scoreCompatibilite: (json['scoreCompatibilite'] ?? 0).toDouble(),
        competencesAcquises: json['competencesAcquises'] ?? 0,
        competencesRequises: json['competencesRequises'] ?? 0,
        competencesManquantes:
            List<String>.from(json['competencesManquantes'] ?? []),
      );
}

class CompetenceRequest {
  final String titre;
  final String? description;
  final String categorie;
  final int niveauEstime;
  final String? source;
  final bool? estVisible;

  CompetenceRequest({
    required this.titre,
    this.description,
    required this.categorie,
    required this.niveauEstime,
    this.source,
    this.estVisible,
  });

  Map<String, dynamic> toJson() => {
        'titre': titre,
        'description': description,
        'categorie': categorie,
        'niveauEstime': niveauEstime,
        'source': source,
        'estVisible': estVisible,
      };
}
