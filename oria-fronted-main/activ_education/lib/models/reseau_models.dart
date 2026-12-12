class PublicationResponse {
  final String trackingId;
  final String auteurTrackingId;
  final String? auteurNom;
  final String? auteurRole;
  final String contenu;
  final String typePublication;
  final String? tags;
  final int nombreReactions;
  final int nombreCommentaires;
  final bool estAuteur;
  final String? createdAt;

  PublicationResponse({
    required this.trackingId,
    required this.auteurTrackingId,
    this.auteurNom,
    this.auteurRole,
    required this.contenu,
    required this.typePublication,
    this.tags,
    required this.nombreReactions,
    required this.nombreCommentaires,
    required this.estAuteur,
    this.createdAt,
  });

  factory PublicationResponse.fromJson(Map<String, dynamic> json) =>
      PublicationResponse(
        trackingId: json['trackingId'] ?? '',
        auteurTrackingId: json['auteurTrackingId'] ?? '',
        auteurNom: json['auteurNom'],
        auteurRole: json['auteurRole'],
        contenu: json['contenu'] ?? '',
        typePublication: json['typePublication'] ?? 'PUBLICATION',
        tags: json['tags'],
        nombreReactions: json['nombreReactions'] ?? 0,
        nombreCommentaires: json['nombreCommentaires'] ?? 0,
        estAuteur: json['estAuteur'] ?? false,
        createdAt: json['createdAt'],
      );
}

class CommentaireResponse {
  final String trackingId;
  final String publicationTrackingId;
  final String auteurTrackingId;
  final String? auteurNom;
  final String contenu;
  final String? createdAt;

  CommentaireResponse({
    required this.trackingId,
    required this.publicationTrackingId,
    required this.auteurTrackingId,
    this.auteurNom,
    required this.contenu,
    this.createdAt,
  });

  factory CommentaireResponse.fromJson(Map<String, dynamic> json) =>
      CommentaireResponse(
        trackingId: json['trackingId'] ?? '',
        publicationTrackingId: json['publicationTrackingId'] ?? '',
        auteurTrackingId: json['auteurTrackingId'] ?? '',
        auteurNom: json['auteurNom'],
        contenu: json['contenu'] ?? '',
        createdAt: json['createdAt'],
      );
}
