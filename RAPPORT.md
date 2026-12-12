# Rapport de projet

**Titre :** Oria — Plateforme d'orientation scolaire et universitaire au Togo
**Équipe :** Oria (Activ'Education)
**Date :** Novembre 2026

---

## 1. Objet du rapport

Ce rapport présente le travail réalisé dans le cadre du projet Oria. Il décrit le contexte du projet, les objectifs fixés au départ, les travaux menés phase par phase, les résultats obtenus à ce jour, les difficultés rencontrées ainsi que les solutions apportées, et enfin les chantiers restants.

---

## 2. Contexte et problématique

Au Togo, chaque année, des milliers d'élèves terminent leur cycle scolaire sans information fiable sur la suite : quelles filières existent, quelles écoles ou universités les proposent, sous quelles conditions d'admission, et vers quels métiers elles mènent. Cette information est éparpillée, souvent transmise par bouche-à-oreille, et parfois simplement inaccessible pour les familles sans proche dans l'enseignement supérieur. Pendant ce temps, les conseillers d'orientation, en nombre trop faible, ne peuvent accompagner toute une génération.

Oria est né de ce constat, avec une ambition simple : **donner à chaque élève, depuis son téléphone, un accompagnement personnel dans son orientation**, appuyé sur des données réelles des établissements du Togo et sur une intelligence artificielle capable de dialogue et de recommandation.

---

## 3. Objectifs fixés

Quatre objectifs ont été fixés au lancement :

1. **Une application mobile pour les élèves** : création de profil, diagnostic des goûts et des notes, catalogues d'écoles et de filières, aide à la décision.
2. **Un espace d'administration complet** : gestion du catalogue, des quiz d'orientation et des utilisateurs.
3. **Des espaces pour les conseillers et les établissements** : rendez-vous, messages, publication de bulletins d'information.
4. **Une intelligence artificielle utile et fiable** : un assistant qui répond aux questions de l'élève en respectant son profil et en ne citant que des établissements réels.

---

## 4. Travaux réalisés

### Phase 1 — Cadrage et conception

Le projet a d'abord été défini sur le papier : problématique, cahier des charges, spécifications fonctionnelles et techniques, recensement des fonctionnalités. Seize user stories ont été rédigées pour les trois profils (élève, administrateur, établissement), accompagnées de parcours utilisateurs détaillés, cas limites compris (profil incomplet, absence de résultat, perte de connexion). Une charte graphique et des maquettes d'écrans ont été produites pour l'application mobile, le backoffice et le portail écoles.

### Phase 2 — Socle technique et sécurité

Une plateforme solide a été construite pour tenir la charge dans la durée : base de données avec capacité de recherche par similarité, stockage de fichiers (images, vidéos, documents), mise en cache et protection contre les abus.

La sécurité a été traitée comme un pilier, et non comme un ajout final : comptes personnels avec rôles clairement séparés (élève, parent, conseiller, administrateur, établissement, super-administrateur), authentification robuste avec double authentification optionnelle, consentement explicite pour le traitement des données des mineurs, et contrôle d'accès vérifié sur chaque information exposée, de sorte que personne ne consulte le dossier d'autrui.

### Phase 3 — L'application mobile côté élève

L'application mobile est le cœur visible du projet. Elle compte aujourd'hui près de soixante écrans qui couvrent le parcours complet de l'élève :

- **Inscription et profil** : présentation du service, inscription en trois étapes, connexion, gestion du profil (classe, ville, aspirations).
- **Le diagnostic d'orientation** : questionnaire fondé sur le modèle RIASEC, saisie des notes du bac avec leurs coefficients, puis un résultat personnalisé avec les familles de métiers et de filières recommandées.
- **L'exploration** : catalogue national des séries, filières, métiers et établissements, avec recherche, fiches détaillées (programmes, débouchés, contacts, médias) et favoris.
- **L'accompagnement humain** : prise de rendez-vous avec un conseiller, messagerie privée en temps quasi réel, notifications et alertes sur les bulletins des écoles suivies.
- **Le simulateur de parcours** : l'élève peut tester « que se passe-t-il si je choisis la filière X ? » et visualiser les conséquences sur ses possibles futurs.

L'application gère raisonnablement le mode hors-ligne (consultation des contenus déjà chargés) et reprend automatiquement les actions en attente dès le retour du réseau.

### Phase 4 — L'espace d'administration (backoffice)

L'administration web a été montée de zéro et compte aujourd'hui une trentaine de pages sur trois niveaux d'accès :

- **L'administrateur** : tableau de bord général, gestion des élèves, parents, conseillers et établissements, gestion du catalogue (filières, séries, métiers, seuils d'admission), création et édition des quiz, modération de la foire aux questions, notifications.
- **Le conseiller** : rendez-vous planifiés, messagerie, suivi des utilisateurs, statistiques, consultation de l'évolution de ses élèves.
- **Le super-administrateur** : supervision globale, journaux système, paramètres de la plateforme.

### Phase 5 — Intelligence artificielle

C'est la partie la plus différenciante du projet :

- **L'assistant Oria** : un chatbot qui répond à des questions posées en langage courant (« Je suis bon en maths et j'aime le dessin, que faire après le bac ? »). Il ne répond pas au hasard : il consulte d'abord la base d'établissements et de fiches réelles avant de composer sa réponse, afin de ne jamais mentionner d'école inventée, et il tient compte du profil de l'élève pour personnaliser les pistes.
- **L'analyse des bulletins** : l'élève peut photographier son bulletin scolaire ; la plateforme en extrait automatiquement les notes pour alimenter son profil et affiner les recommandations.
- **L'accès vocal** : l'assistant est accessible au son de la voix, pour s'adapter au public adolescent.
- **Le suivi de l'évolution de l'élève** : une douzaine de moteurs d'évaluation observent la progression (notes, intérêts, engagement, confiance, correspondance avec le marché) pour produire une vision intelligente du parcours.
- **La prédiction d'orientation** : un modèle statistique, entraîné d'abord sur des données de démonstration puis sur les trajectoires enregistrées par la plateforme, estime la probabilité de réussite d'un élève dans une filière donnée. Un dispositif de collecte des résultats réels permet de le ré-enrainer régulièrement.

### Phase 6 — Données réelles du Togo

Une attention particulière a été portée à la vraisemblance des contenus : constitution d'un référentiel des établissements d'enseignement supérieur du Togo, import de plus de deux cents fiches d'établissements (universités publiques, instituts privés, écoles professionnelles), et rédaction de scénarios de démonstration reflétant la vie réelle d'élèves du pays.

### Phase 7 — Portail des établissements

Un portail web léger permet à un établissement habilité de publier ses bulletins d'information (ouvertures des inscriptions, journées portes ouvertes, concours) directement sur la plateforme. L'information est aussitôt diffusée aux élèves qui suivent cette école ou la filière concernée.

### Phase 8 — Qualité, tests et documentation

Le développement a été accompagné d'une discipline qualité : un large jeu de tests automatiques côté serveur (authentification, moteurs d'évaluation, contrôle des accès), des tests d'intégration côté application, et une documentation complète (architecture, précision des emplacements de données, procédures de déploiement, guides). Les points de fragilité relevés en cours de route ont fait l'objet d'un suivi documenté.

---

## 5. Résultats obtenus

| Livrable | État |
|---|---|
| Application mobile élèves | Développée : près de 60 écrans (diagnostic, catalogues, messagerie, rendez-vous, IA) |
| Backoffice web admin / conseiller / super-admin | Développé : une trentaine de pages |
| Serveur sécurisé | Développé : une trentaine de domaines fonctionnels, tous les accès contrôlés |
| Assistant IA Oria (chat, bulletins, vocal) | Développé et connecté aux données réelles |
| Suivi d'évolution et prédiction d'orientation | Développés et testés ; ré-enrainement prévu au fil des données réelles |
| Portail de publication des établissements | Développé |
| Référentiel des établissements du Togo | Importé : plus de 200 fiches |
| Documentation et procédures | Complètes |

---

## 6. Difficultés rencontrées et solutions apportées

- **Absence de source centralisée sur les établissements** : résolue par la constitution manuelle du référentiel à partir de sources officielles, puis par la contribution directe des établissements via le portail.
- **Risque que l'IA invente des écoles** : résolu par une architecture où l'assistant ne s'appuie que sur les documents réels de la base avant de répondre.
- **Profils d'élèves incomplets, qui vident de leur valeur les recommandations** : traité par des invitations à compléter le profil (messages, bandeau dans l'application, profil minimal requis avant d'utiliser l'assistant).
- **Connectivité limitée des élèves** : traitée par un mode dégradé (consultation locale des contenus déjà chargés, reprise des actions en attente).
- **Organisation des responsabilités** : chaque école gère sa propre fiche, chaque conseiller sa propre liste d'élèves, l'administrateur supervise l'ensemble et le super-administrateur consulte les journaux d'erreurs. Ces règles sont testées automatiquement.

---

## 7. Ce qui reste à faire

Priorités de la prochaine période :

1. Activer la recherche IA par similarité sur toute la base ; le correctif de correspondance interne est identifié.
2. Finaliser la chaîne de mise en production (construction du serveur et de l'application d'administration, déploiement scripté).
3. Collecter davantage de résultats d'orientation réels pour entraîner le modèle de prédiction uniquement sur des données réelles.
4. Renforcer la protection des données : rotation des clés, vérification finale des droits d'accès, uniformisation des procédures de données.
5. Compléter les derniers écrans d'état de l'application (chargement, hors-ligne, page introuvable) pour l'usage réel.

---

## 8. Conclusion

En quelques mois, Oria est passé d'un constat à une plateforme complète : application mobile vivante, administration web accessible, assistant IA connecté aux établissements réels du Togo, moteurs d'évaluation et de prédiction, et portail de publication pour les établissements.

Oria ne se réduit pas à une « recherche d'école » : il accompagne l'élève du premier questionnaire jusqu'au rendez-vous avec un conseiller, en faisant dialoguer les données réelles du pays, l'intelligence artificielle et le réseau humain de conseillers. Le chemin restant — déploiement, recherche sémantique complète, données réelles pour la prédiction — est balisé et documenté ; le socle, lui, est posé et conforme au cahier des charges initial.
