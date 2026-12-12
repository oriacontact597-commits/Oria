// lib/models/simulateur_models.dart
//
// DTOs Flutter pour le module Simulateur (Chantiers A + B).
// Couvrent les endpoints /api/v1/simulateur/explorer,
// /api/v1/simulateur/comparer, /api/v1/simulateur/scenarios-types.

/// Catégorie d'un scénario type (Chantier B).
///
/// Côté backend, l'enum est trié par `ordinal()` puis par titre — on reproduit
/// l'ordre logique ici pour pouvoir afficher les templates groupés par
/// catégorie côté front si besoin.
enum CategorieTemplate {
  PROGRESSION_NOTES,
  MOBILITE_GEO,
  ALTERNATIVE_FILIERE,
  TRANSITION_SERIE,
  OPTION_MATIERE,
  ETABLISSEMENT;

  /// Libellé français pour l'UI.
  String get label {
    switch (this) {
      case CategorieTemplate.PROGRESSION_NOTES:
        return 'Progression des notes';
      case CategorieTemplate.MOBILITE_GEO:
        return 'Mobilité géographique';
      case CategorieTemplate.ALTERNATIVE_FILIERE:
        return 'Alternative de filière';
      case CategorieTemplate.TRANSITION_SERIE:
        return 'Changement de série';
      case CategorieTemplate.OPTION_MATIERE:
        return 'Option matière';
      case CategorieTemplate.ETABLISSEMENT:
        return 'Type d\'établissement';
    }
  }
}

/// Un template de scénario préfabriqué (cf. GET /scenarios-types).
///
/// Le backend `ScenarioTemplate` est un record Java contenant un
/// `Supplier<ScenarioRequest>` non sérialisable. Jackson l'ignore donc
/// silencieusement — le JSON ne porte que les 4 champs ci-dessous.
class ScenarioTemplateModel {
  final String trackingId;
  final String titre;
  final String description;
  final CategorieTemplate categorie;

  const ScenarioTemplateModel({
    required this.trackingId,
    required this.titre,
    required this.description,
    required this.categorie,
  });

  factory ScenarioTemplateModel.fromJson(Map<String, dynamic> json) {
    final catStr = json['categorie'] as String? ?? '';
    return ScenarioTemplateModel(
      trackingId: json['trackingId']?.toString() ?? '',
      titre: json['titre'] ?? '',
      description: json['description'] ?? '',
      categorie: _parseCategorie(catStr),
    );
  }

  static CategorieTemplate _parseCategorie(String s) {
    for (final c in CategorieTemplate.values) {
      if (c.name == s) return c;
    }
    return CategorieTemplate.PROGRESSION_NOTES;
  }
}

/// Filière compatible avec un scénario donné (cf. ScenarioResult.FiliereMatch).
class FiliereMatchModel {
  final String trackingId;
  final String titre;
  final String resume;
  final String? domaine;
  final String? duree;
  final String? niveauRequis;
  final double scoreCompatibilite;
  final int seuilsValides;
  final int seuilsTotal;

  const FiliereMatchModel({
    required this.trackingId,
    required this.titre,
    required this.resume,
    this.domaine,
    this.duree,
    this.niveauRequis,
    this.scoreCompatibilite = 0.0,
    this.seuilsValides = 0,
    this.seuilsTotal = 0,
  });

  factory FiliereMatchModel.fromJson(Map<String, dynamic> json) =>
      FiliereMatchModel(
        trackingId: json['trackingId']?.toString() ?? '',
        titre: json['titre'] ?? '',
        resume: json['resume'] ?? '',
        domaine: json['domaine'],
        duree: json['duree'],
        niveauRequis: json['niveauRequis'],
        scoreCompatibilite: (json['scoreCompatibilite'] as num?)?.toDouble() ?? 0.0,
        seuilsValides: (json['seuilsValides'] as num?)?.toInt() ?? 0,
        seuilsTotal: (json['seuilsTotal'] as num?)?.toInt() ?? 0,
      );
}

/// Métier suggéré pour un scénario (cf. ScenarioResult.MetierCible).
class MetierCibleModel {
  final String trackingId;
  final String titre;
  final String resume;
  final String? secteur;
  final String? fourchetteSalaire;

  const MetierCibleModel({
    required this.trackingId,
    required this.titre,
    required this.resume,
    this.secteur,
    this.fourchetteSalaire,
  });

  factory MetierCibleModel.fromJson(Map<String, dynamic> json) =>
      MetierCibleModel(
        trackingId: json['trackingId']?.toString() ?? '',
        titre: json['titre'] ?? '',
        resume: json['resume'] ?? '',
        secteur: json['secteur'],
        fourchetteSalaire: json['fourchetteSalaire'],
      );
}

/// Établissement suggéré (cf. ScenarioResult.EtablissementCible).
class EtablissementCibleModel {
  final String trackingId;
  final String titre;
  final String? ville;
  final String? type;
  final String? niveau;
  final bool estPublic;
  final List<String> filieresProposeesTitres;

  const EtablissementCibleModel({
    required this.trackingId,
    required this.titre,
    this.ville,
    this.type,
    this.niveau,
    this.estPublic = true,
    this.filieresProposeesTitres = const [],
  });

  factory EtablissementCibleModel.fromJson(Map<String, dynamic> json) =>
      EtablissementCibleModel(
        trackingId: json['trackingId']?.toString() ?? '',
        titre: json['titre'] ?? '',
        ville: json['ville'],
        type: json['type'],
        niveau: json['niveau'],
        estPublic: json['estPublic'] != false,
        filieresProposeesTitres: (json['filieresProposeesTitres'] as List?)
                ?.map((e) => e?.toString() ?? '')
                .where((s) => s.isNotEmpty)
                .toList() ??
            const [],
      );
}

/// Stats agrégées d'un scénario (cf. ScenarioResult.StatsRecap).
class StatsRecapModel {
  final int totalFilieres;
  final int totalMetiers;
  final int totalEtablissements;
  final double scoreMoyenCompatibilite;
  final double dureeMin;
  final double dureeMax;

  const StatsRecapModel({
    this.totalFilieres = 0,
    this.totalMetiers = 0,
    this.totalEtablissements = 0,
    this.scoreMoyenCompatibilite = 0.0,
    this.dureeMin = 0.0,
    this.dureeMax = 0.0,
  });

  factory StatsRecapModel.fromJson(Map<String, dynamic> json) => StatsRecapModel(
        totalFilieres: (json['totalFilieres'] as num?)?.toInt() ?? 0,
        totalMetiers: (json['totalMetiers'] as num?)?.toInt() ?? 0,
        totalEtablissements: (json['totalEtablissements'] as num?)?.toInt() ?? 0,
        scoreMoyenCompatibilite:
            (json['scoreMoyenCompatibilite'] as num?)?.toDouble() ?? 0.0,
        dureeMin: (json['dureeMin'] as num?)?.toDouble() ?? 0.0,
        dureeMax: (json['dureeMax'] as num?)?.toDouble() ?? 0.0,
      );
}

/// Score d'un scénario donné pour une filière commune (cf. DeltaParScenario).
class DeltaParScenarioModel {
  final String scenarioTitre;
  final double score;

  const DeltaParScenarioModel({
    required this.scenarioTitre,
    required this.score,
  });

  factory DeltaParScenarioModel.fromJson(Map<String, dynamic> json) =>
      DeltaParScenarioModel(
        scenarioTitre: json['scenarioTitre'] ?? '',
        score: (json['score'] as num?)?.toDouble() ?? 0.0,
      );
}

/// Synthèse comparative (Chantier A — sortie de /comparer).
///
/// Présent uniquement quand le résultat vient de {@code /comparer} :
/// `ScenarioResult.getComparaison()` est non-null. Pour un {@code /explorer}
/// simple, ce champ est `null`.
class ComparaisonAnalyseModel {
  final String? meilleurScenario;
  final String? pireScenario;
  final double scoreMoyenMax;
  final double scoreMoyenMin;
  final int nombreFilieresCommunes;
  final int nombreScenarios;
  final Map<String, List<DeltaParScenarioModel>> deltasParFiliere;
  final String? synthese;

  const ComparaisonAnalyseModel({
    this.meilleurScenario,
    this.pireScenario,
    this.scoreMoyenMax = 0.0,
    this.scoreMoyenMin = 0.0,
    this.nombreFilieresCommunes = 0,
    this.nombreScenarios = 0,
    this.deltasParFiliere = const {},
    this.synthese,
  });

  factory ComparaisonAnalyseModel.fromJson(Map<String, dynamic> json) {
    final raw = (json['deltasParFiliere'] as Map?) ?? {};
    final deltas = <String, List<DeltaParScenarioModel>>{};
    raw.forEach((k, v) {
      if (v is List) {
        deltas[k.toString()] = v
            .whereType<Map<String, dynamic>>()
            .map(DeltaParScenarioModel.fromJson)
            .toList();
      }
    });
    return ComparaisonAnalyseModel(
      meilleurScenario: json['meilleurScenario'],
      pireScenario: json['pireScenario'],
      scoreMoyenMax: (json['scoreMoyenMax'] as num?)?.toDouble() ?? 0.0,
      scoreMoyenMin: (json['scoreMoyenMin'] as num?)?.toDouble() ?? 0.0,
      nombreFilieresCommunes:
          (json['nombreFilieresCommunes'] as num?)?.toInt() ?? 0,
      nombreScenarios: (json['nombreScenarios'] as num?)?.toInt() ?? 0,
      deltasParFiliere: deltas,
      synthese: json['synthese'],
    );
  }
}

/// Résultat complet d'un scénario (cf. ScenarioResult).
///
/// Le front utilise principalement les champs `titre`, `filieres`,
/// `metiers`, `etablissements`, `stats`. `comparaison` n'est non-null
/// que sur la sortie de `/comparer` (et attaché au PREMIER résultat de
/// la liste, cf. commentaire dans `BulletinUploadOrchestratorImpl` côté
/// backend).
class ScenarioResultModel {
  final String? titre;
  final String? serieTitre;
  final List<FiliereMatchModel> filieres;
  final List<MetierCibleModel> metiers;
  final List<EtablissementCibleModel> etablissements;
  final StatsRecapModel? stats;
  final ComparaisonAnalyseModel? comparaison;

  const ScenarioResultModel({
    this.titre,
    this.serieTitre,
    this.filieres = const [],
    this.metiers = const [],
    this.etablissements = const [],
    this.stats,
    this.comparaison,
  });

  factory ScenarioResultModel.fromJson(Map<String, dynamic> json) =>
      ScenarioResultModel(
        titre: json['titre'],
        serieTitre: json['serieTitre'],
        filieres: (json['filieres'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(FiliereMatchModel.fromJson)
                .toList() ??
            const [],
        metiers: (json['metiers'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(MetierCibleModel.fromJson)
                .toList() ??
            const [],
        etablissements: (json['etablissements'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(EtablissementCibleModel.fromJson)
                .toList() ??
            const [],
        stats: json['stats'] == null
            ? null
            : StatsRecapModel.fromJson(json['stats'] as Map<String, dynamic>),
        comparaison: json['comparaison'] == null
            ? null
            : ComparaisonAnalyseModel.fromJson(
                json['comparaison'] as Map<String, dynamic>),
      );
}
