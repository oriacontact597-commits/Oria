// lib/models/bulletin_models.dart
//
// DTOs Flutter pour l'upload de bulletin (Chantier C).
// Couvrent les endpoints POST /api/v1/eleves/{id}/bulletins et /bulletins/batch.
//
// On réutilise les modèles existants `NoteResponse` (academic_models.dart)
// et `Recommandation3SignauxModel` (prediction_models.dart) pour éviter
// la duplication. Seul le `BulletinUploadResponse` est nouveau, car il
// agrège des champs propres au flux (notes extraites, echo période).

/// Réponse de la preview OCR (notes extraites sans sauvegarde).
///
/// Retourné par POST /api/v1/eleves/{id}/bulletins/preview
class PreviewBulletinResponseModel {
  final String documentTrackingId;
  final List<NoteExtraiteModel> notesExtraites;
  final String? periode;
  final String? anneeScolaire;
  final String? semestreOuTrimestre;
  final String? message;

  const PreviewBulletinResponseModel({
    required this.documentTrackingId,
    this.notesExtraites = const [],
    this.periode,
    this.anneeScolaire,
    this.semestreOuTrimestre,
    this.message,
  });

  factory PreviewBulletinResponseModel.fromJson(Map<String, dynamic> json) =>
      PreviewBulletinResponseModel(
        documentTrackingId: json['documentTrackingId']?.toString() ?? '',
        notesExtraites: (json['notesExtraites'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(NoteExtraiteModel.fromJson)
                .toList() ??
            const [],
        periode: json['periode'],
        anneeScolaire: json['anneeScolaire'],
        semestreOuTrimestre: json['semestreOuTrimestre'],
        message: json['message'],
      );
}

/// Note extraite par l'OCR (PDFBox ou OpenAI Vision).
///
/// Côté backend, c'est un record Java `OcrService.NoteExtraite` :
/// `public record NoteExtraite(String matiere, double note, double coefficient) {}`.
class NoteExtraiteModel {
  final String matiere;
  final double note;
  final double coefficient;

  const NoteExtraiteModel({
    required this.matiere,
    required this.note,
    required this.coefficient,
  });

  factory NoteExtraiteModel.fromJson(Map<String, dynamic> json) =>
      NoteExtraiteModel(
        matiere: json['matiere'] ?? '',
        note: (json['note'] as num?)?.toDouble() ?? 0.0,
        coefficient: (json['coefficient'] as num?)?.toDouble() ?? 1.0,
      );
}

/// Note effectivement persistée (cf. NoteSaisiManuelResponse backend).
///
/// Note : on a ici un modèle dédié (et non `NoteResponse` d'academic_models)
/// parce que la réponse du bulletin inclut `createdAt` (LocalDateTime) et
/// `eleveTrackingId` (UUID), et qu'on veut garder la conversion des dates
/// cohérente avec ce que renvoie l'orchestrateur.
class NoteSaisiManuelResponseModel {
  final String trackingId;
  final String matiere;
  final double note;
  final int? coefficient;
  final String? anneeScolaire;
  final String? semestreOuTrimestre;
  final String eleveTrackingId;
  final DateTime? createdAt;

  const NoteSaisiManuelResponseModel({
    required this.trackingId,
    required this.matiere,
    required this.note,
    this.coefficient,
    this.anneeScolaire,
    this.semestreOuTrimestre,
    required this.eleveTrackingId,
    this.createdAt,
  });

  factory NoteSaisiManuelResponseModel.fromJson(Map<String, dynamic> json) =>
      NoteSaisiManuelResponseModel(
        trackingId: json['trackingId']?.toString() ?? '',
        matiere: json['matiere'] ?? '',
        note: (json['note'] as num?)?.toDouble() ?? 0.0,
        coefficient: (json['coefficient'] as num?)?.toInt(),
        anneeScolaire: json['anneeScolaire'],
        semestreOuTrimestre: json['semestreOuTrimestre'],
        eleveTrackingId: json['eleveTrackingId']?.toString() ?? '',
        createdAt: json['createdAt'] != null
            ? DateTime.tryParse(json['createdAt'].toString())
            : null,
      );
}

/// Réponse consolidée d'un upload de bulletin (mono ou batch).
///
/// Renvoie tout ce que le front doit afficher dans un seul objet :
/// document uploadé, notes extraites, notes créées, recommandation 3
/// signaux, et un message de résumé. Le `trackingId` retourné ici est
/// dérivé côté backend (UUID.nameUUIDFromBytes("bulletin-" + id interne))
/// — voir `BulletinUploadOrchestratorImpl` pour le détail.
///
/// Le champ `periode` est un String ("DEBUT" | "MILIEU" | "FIN") plutôt
/// qu'un enum, pour rester simple côté UI (le front fait son propre
/// mapping label). `anneeScolaire` et `semestreOuTrimestre` sont des
/// échos pour l'affichage.
class BulletinUploadResponseModel {
  final String trackingId;
  final List<NoteExtraiteModel> notesExtraites;
  final List<NoteSaisiManuelResponseModel> notesCrees;
  final Map<String, dynamic>? recommandation; // shape de Recommandation3SignauxModel.fromJson
  final String? periode;
  final String? anneeScolaire;
  final String? semestreOuTrimestre;
  final String? message;

  const BulletinUploadResponseModel({
    required this.trackingId,
    this.notesExtraites = const [],
    this.notesCrees = const [],
    this.recommandation,
    this.periode,
    this.anneeScolaire,
    this.semestreOuTrimestre,
    this.message,
  });

  factory BulletinUploadResponseModel.fromJson(Map<String, dynamic> json) =>
      BulletinUploadResponseModel(
        trackingId: json['trackingId']?.toString() ?? '',
        notesExtraites: (json['notesExtraites'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(NoteExtraiteModel.fromJson)
                .toList() ??
            const [],
        notesCrees: (json['notesCrees'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(NoteSaisiManuelResponseModel.fromJson)
                .toList() ??
            const [],
        recommandation: json['recommandation'] is Map
            ? Map<String, dynamic>.from(json['recommandation'] as Map)
            : null,
        periode: json['periode'],
        anneeScolaire: json['anneeScolaire'],
        semestreOuTrimestre: json['semestreOuTrimestre'],
        message: json['message'],
      );
}
