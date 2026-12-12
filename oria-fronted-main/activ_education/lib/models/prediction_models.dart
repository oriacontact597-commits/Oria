// lib/models/prediction_models.dart
//
// DTOs pour le Module Prédiction & Recommandation IA — Phase 4.
// Couvrent les endpoints /api/v1/niveaux, /api/v1/filieres,
// /api/v1/eleves/{id}/notes-historique, /api/v1/eleves/{id}/recommandation-ia/v2.

/// Un niveau scolaire canonique (cf. enum `NiveauScolaire` côté backend).
class NiveauModel {
  final String code; // ex. "LYCEE_TLE"
  final String label; // ex. "Terminale"
  final String categorie; // "college" | "secondaire" | "superieur"
  final String codeCourt; // ex. "TLE"

  const NiveauModel({
    required this.code,
    required this.label,
    required this.categorie,
    required this.codeCourt,
  });

  factory NiveauModel.fromJson(Map<String, dynamic> json) => NiveauModel(
        code: json['code'] ?? '',
        label: json['label'] ?? '',
        categorie: json['categorie'] ?? '',
        codeCourt: json['codeCourt'] ?? '',
      );
}

/// Filière telle que renvoyée par GET /api/v1/filieres?niveau=...
class FilierePourNiveauModel {
  final String trackingId;
  final String titre;
  final String domaine;
  final String duree;
  final List<String> niveauxEligibles;
  final bool aNiveauPrincipal;

  const FilierePourNiveauModel({
    required this.trackingId,
    required this.titre,
    required this.domaine,
    required this.duree,
    required this.niveauxEligibles,
    required this.aNiveauPrincipal,
  });

  factory FilierePourNiveauModel.fromJson(Map<String, dynamic> json) =>
      FilierePourNiveauModel(
        trackingId: json['trackingId'] ?? '',
        titre: json['titre'] ?? '',
        domaine: json['domaine'] ?? '',
        duree: json['duree'] ?? '',
        niveauxEligibles: (json['niveauxEligibles'] as List?)
                ?.map((e) => e?.toString() ?? '')
                .where((s) => s.isNotEmpty)
                .toList() ??
            const [],
        aNiveauPrincipal: json['aNiveauPrincipal'] == true,
      );
}

/// Requête d'ajout d'une ligne d'historique de notes (bulletin).
class NoteHistoriqueRequest {
  final String anneeScolaire; // ex. "2024-2025"
  final String classe; // ex. "Terminale C"
  final String? niveau; // code canonique ou libellé libre (parse() tolérant)
  final String? matiere; // null si moyenne générale
  final double moyenne; // 0..20
  final bool estPartielle;
  final bool estMoyenneGenerale;

  const NoteHistoriqueRequest({
    required this.anneeScolaire,
    required this.classe,
    this.niveau,
    this.matiere,
    required this.moyenne,
    this.estPartielle = false,
    this.estMoyenneGenerale = false,
  });

  Map<String, dynamic> toJson() => {
        'anneeScolaire': anneeScolaire,
        'classe': classe,
        if (niveau != null) 'niveau': niveau,
        if (matiere != null) 'matiere': matiere,
        'moyenne': moyenne,
        'estPartielle': estPartielle,
        'estMoyenneGenerale': estMoyenneGenerale,
      };
}

/// Réponse d'une ligne d'historique de notes.
class NoteHistoriqueResponse {
  final String trackingId;
  final String anneeScolaire;
  final String classe;
  final String? niveau;
  final String? niveauLabel;
  final String? matiere;
  final double moyenne;
  final bool estPartielle;
  final bool estMoyenneGenerale;
  final String source;

  const NoteHistoriqueResponse({
    required this.trackingId,
    required this.anneeScolaire,
    required this.classe,
    this.niveau,
    this.niveauLabel,
    this.matiere,
    required this.moyenne,
    this.estPartielle = false,
    this.estMoyenneGenerale = false,
    this.source = 'SAISIE_MANUELLE',
  });

  factory NoteHistoriqueResponse.fromJson(Map<String, dynamic> json) =>
      NoteHistoriqueResponse(
        trackingId: json['trackingId'] ?? '',
        anneeScolaire: json['anneeScolaire'] ?? '',
        classe: json['classe'] ?? '',
        niveau: json['niveau'],
        niveauLabel: json['niveauLabel'],
        matiere: json['matiere'],
        moyenne: (json['moyenne'] as num?)?.toDouble() ?? 0.0,
        estPartielle: json['estPartielle'] == true,
        estMoyenneGenerale: json['estMoyenneGenerale'] == true,
        source: json['source'] ?? 'SAISIE_MANUELLE',
      );
}

/// Profil élève agrégé (sous-partie de Recommandation3SignauxModel).
class ProfilEleveModel {
  final String? niveau;
  final String? profilDecouvert; // ex. "RIA"
  final List<double> riasec; // 6 dims (R,I,A,S,E,C) normalisées 0..1
  final double? noteActuelle;
  final double? noteExtrapol; // backend: "noteExtrapolée"
  final double? pente;
  final double confianceTrajectoire; // 0..1

  const ProfilEleveModel({
    this.niveau,
    this.profilDecouvert,
    this.riasec = const [],
    this.noteActuelle,
    this.noteExtrapol,
    this.pente,
    this.confianceTrajectoire = 0.0,
  });

  factory ProfilEleveModel.fromJson(Map<String, dynamic> json) =>
      ProfilEleveModel(
        niveau: json['niveau'],
        profilDecouvert: json['profilDecouvert'],
        riasec: (json['riasec'] as List?)
                ?.map((e) => (e as num).toDouble())
                .toList() ??
            const [],
        noteActuelle: (json['noteActuelle'] as num?)?.toDouble(),
        // Backend field is "noteExtrapolée" (UTF-8 "é" — U+00E9) — Dart
        // identifiers can't have accents, so we read it via the
        // raw-Map access rather than renaming the backend DTO.
        noteExtrapol: (json['noteExtrapolée'] as num?)?.toDouble(),
        pente: (json['pente'] as num?)?.toDouble(),
        confianceTrajectoire:
            (json['confianceTrajectoire'] as num?)?.toDouble() ?? 0.0,
      );
}

/// Une filière scorée par le moteur 3 signaux.
class FiliereScoreeModel {
  final String trackingId;
  final String titre;
  final String domaine;
  final String duree;
  final double scoreAspiration; // 0..1
  final double scoreRealite; // 0..1
  final double scoreEngagement; // 0..1
  final double scoreFinal; // 0..1
  final bool estDecouverte;
  final String? raisonClassement;

  const FiliereScoreeModel({
    required this.trackingId,
    required this.titre,
    required this.domaine,
    required this.duree,
    required this.scoreAspiration,
    required this.scoreRealite,
    required this.scoreEngagement,
    required this.scoreFinal,
    this.estDecouverte = false,
    this.raisonClassement,
  });

  factory FiliereScoreeModel.fromJson(Map<String, dynamic> json) =>
      FiliereScoreeModel(
        trackingId: json['trackingId'] ?? '',
        titre: json['titre'] ?? '',
        domaine: json['domaine'] ?? '',
        duree: json['duree'] ?? '',
        scoreAspiration: (json['scoreAspiration'] as num?)?.toDouble() ?? 0.0,
        scoreRealite: (json['scoreRealite'] as num?)?.toDouble() ?? 0.0,
        scoreEngagement: (json['scoreEngagement'] as num?)?.toDouble() ?? 0.0,
        scoreFinal: (json['scoreFinal'] as num?)?.toDouble() ?? 0.0,
        estDecouverte: json['estDecouverte'] == true,
        raisonClassement: json['raisonClassement'],
      );
}

/// Réponse complète du moteur 3 signaux
/// (GET /api/v1/eleves/{trackingId}/recommandation-ia/v2).
class Recommandation3SignauxModel {
  final String? eleveTrackingId;
  final List<FiliereScoreeModel> top;
  final double poidsAspiration;
  final double poidsRealite;
  final double poidsEngagement;
  final int decouvertesAjoutees;
  final ProfilEleveModel? profil;

  const Recommandation3SignauxModel({
    this.eleveTrackingId,
    this.top = const [],
    this.poidsAspiration = 0.35,
    this.poidsRealite = 0.50,
    this.poidsEngagement = 0.15,
    this.decouvertesAjoutees = 0,
    this.profil,
  });

  factory Recommandation3SignauxModel.fromJson(Map<String, dynamic> json) =>
      Recommandation3SignauxModel(
        eleveTrackingId: json['eleveTrackingId'],
        top: (json['top'] as List?)
                ?.map((e) => FiliereScoreeModel.fromJson(
                    e as Map<String, dynamic>))
                .toList() ??
            const [],
        poidsAspiration:
            (json['poidsAspiration'] as num?)?.toDouble() ?? 0.35,
        poidsRealite: (json['poidsRealite'] as num?)?.toDouble() ?? 0.50,
        poidsEngagement:
            (json['poidsEngagement'] as num?)?.toDouble() ?? 0.15,
        decouvertesAjoutees: (json['decouvertesAjoutees'] as num?)?.toInt() ?? 0,
        profil: json['profil'] == null
            ? null
            : ProfilEleveModel.fromJson(json['profil'] as Map<String, dynamic>),
      );
}
