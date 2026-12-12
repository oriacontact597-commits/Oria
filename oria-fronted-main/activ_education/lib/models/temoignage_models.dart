class TemoignageResponse {
  final String trackingId;
  final String auteurNom;
  final String? auteurPhotoUrl;
  final String? auteurTitre;
  final String? filiereSuivie;
  final String? etablissement;
  final String? anneeParcours;
  final String contenu;
  final String? videoUrl;
  final String? metierTrackingId;
  final String? metierNom;
  final String? filiereTrackingId;
  final bool estPublie;
  final bool estEnVedette;
  final int nbVues;
  final String? createdAt;

  TemoignageResponse({
    required this.trackingId, required this.auteurNom, this.auteurPhotoUrl,
    this.auteurTitre, this.filiereSuivie, this.etablissement, this.anneeParcours,
    required this.contenu, this.videoUrl, this.metierTrackingId, this.metierNom,
    this.filiereTrackingId, required this.estPublie, required this.estEnVedette,
    required this.nbVues, this.createdAt,
  });

  factory TemoignageResponse.fromJson(Map<String, dynamic> json) => TemoignageResponse(
    trackingId: json['trackingId'] ?? '',
    auteurNom: json['auteurNom'] ?? '',
    auteurPhotoUrl: json['auteurPhotoUrl'],
    auteurTitre: json['auteurTitre'],
    filiereSuivie: json['filiereSuivie'],
    etablissement: json['etablissement'],
    anneeParcours: json['anneeParcours'],
    contenu: json['contenu'] ?? '',
    videoUrl: json['videoUrl'],
    metierTrackingId: json['metierTrackingId'],
    metierNom: json['metierNom'],
    filiereTrackingId: json['filiereTrackingId'],
    estPublie: json['estPublie'] ?? false,
    estEnVedette: json['estEnVedette'] ?? false,
    nbVues: json['nbVues'] ?? 0,
    createdAt: json['createdAt'],
  );
}
