class BadgeResponse {
  final String trackingId;
  final String code;
  final String nom;
  final String? description;
  final String? icone;
  final String? categorie;
  final String? conditionExplication;
  final bool estObtenu;
  final String? dateObtention;
  final int totalObtenus;

  BadgeResponse({
    required this.trackingId,
    required this.code,
    required this.nom,
    this.description,
    this.icone,
    this.categorie,
    this.conditionExplication,
    required this.estObtenu,
    this.dateObtention,
    required this.totalObtenus,
  });

  factory BadgeResponse.fromJson(Map<String, dynamic> json) => BadgeResponse(
        trackingId: json['trackingId'] ?? '',
        code: json['code'] ?? '',
        nom: json['nom'] ?? '',
        description: json['description'],
        icone: json['icone'],
        categorie: json['categorie'],
        conditionExplication: json['conditionExplication'],
        estObtenu: json['estObtenu'] ?? false,
        dateObtention: json['dateObtention'],
        totalObtenus: json['totalObtenus'] ?? 0,
      );
}
