class DataHubResponse {
  final List<RegionStat> regions;
  final int totalEtablissements;
  final int totalFilieres;
  final Map<String, int> repartitionTypeEtablissement;

  DataHubResponse({
    required this.regions,
    required this.totalEtablissements,
    required this.totalFilieres,
    required this.repartitionTypeEtablissement,
  });

  factory DataHubResponse.fromJson(Map<String, dynamic> json) => DataHubResponse(
        regions: (json['regions'] as List<dynamic>?)
                ?.map((e) => RegionStat.fromJson(e))
                .toList() ??
            [],
        totalEtablissements: json['totalEtablissements'] ?? 0,
        totalFilieres: json['totalFilieres'] ?? 0,
        repartitionTypeEtablissement: Map<String, int>.from(
            (json['repartitionTypeEtablissement'] as Map<String, dynamic>?)?.map(
                    (k, v) => MapEntry(k, (v as num).toInt())) ??
                {}),
      );
}

class RegionStat {
  final String nom;
  final String nomComplet;
  final int nombreEtablissements;
  final Map<String, int> etablissementsParType;
  final double latitude;
  final double longitude;

  RegionStat({
    required this.nom,
    required this.nomComplet,
    required this.nombreEtablissements,
    required this.etablissementsParType,
    required this.latitude,
    required this.longitude,
  });

  factory RegionStat.fromJson(Map<String, dynamic> json) => RegionStat(
        nom: json['nom'] ?? '',
        nomComplet: json['nomComplet'] ?? '',
        nombreEtablissements: json['nombreEtablissements'] ?? 0,
        etablissementsParType: Map<String, int>.from(
            (json['etablissementsParType'] as Map<String, dynamic>?)?.map(
                    (k, v) => MapEntry(k, (v as num).toInt())) ??
                {}),
        latitude: (json['latitude'] ?? 0).toDouble(),
        longitude: (json['longitude'] ?? 0).toDouble(),
      );

  double get densite => nombreEtablissements > 0 ? nombreEtablissements.toDouble() : 0;
}
