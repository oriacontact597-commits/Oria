/// Séries du système éducatif togolais (lycée).
///
/// Hackaton AI4GOOD : valeurs hardcodées pour rester aligné avec le pattern déjà
/// utilisé pour les pays (cf. ancien `register_screen.dart`). Aucun endpoint
/// backend pour les séries — le backend accepte `niveauEtude` en String libre
/// (cf. `EleveRequest.niveauEtude`).
enum SerieLycee {
  a1('A1', 'Sciences Mathématiques'),
  a2('A2', 'Sciences Expérimentales'),
  c('C', 'Mathématiques et Sciences Physiques'),
  d('D', 'Sciences de la Nature'),
  e('E', 'Sciences Économiques'),
  f('F', 'Techniques Quantitatives de Gestion'),
  g('G', 'Techniques Administratives');

  final String code;
  final String label;
  const SerieLycee(this.code, this.label);
}

/// Classes du lycée togolais (Secondaire).
enum ClasseLycee {
  seconde('Seconde'),
  premiere('Première'),
  terminale('Terminale');

  final String label;
  const ClasseLycee(this.label);
}

/// Classes du collège togolais.
enum ClasseCollege {
  sixieme('6ème'),
  cinquieme('5ème'),
  quatrieme('4ème'),
  troisieme('3ème');

  final String label;
  const ClasseCollege(this.label);
}