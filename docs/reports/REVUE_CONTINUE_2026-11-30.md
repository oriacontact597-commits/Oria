# Revue continue du projet ORIA

**Date :** 30 novembre 2026
**Type :** revue documentaire et lecture du code, sans recette runtime dans cette session

## Rapports retrouvés

- [`AUDIT_ORIA.md`](../../AUDIT_ORIA.md) est le document le plus utile pour reprendre les corrections techniques. Il décrit la revue du 18 novembre, les suites du 19 novembre, le suivi de la Seconde au bac et une recette faite avec des données fictives.
- [`RAPPORT.md`](../../RAPPORT.md) est une synthèse générale de novembre 2026. Ses affirmations de complétude et ses chiffres doivent être vérifiés avant une présentation externe.
- [`docs/reports/`](.) contient les journaux et rapports de sessions antérieurs. Plusieurs sont des instantanés de mai à juillet et ne décrivent plus l’arborescence ni l’état actuel.
- [`docs/reports/etat-projet.md`](etat-projet.md), [`docs/ USER_STORIES.md`](../%20USER_STORIES.md) et [`docs/ parcouruti.md `](../%20parcouruti.md%20) sont particulièrement anciens ou incohérents avec le parcours actuel : ils parlent d’« étudiant », de cache hors ligne comme s’il existait déjà, ou d’une orientation immédiate, alors que le produit vise un suivi lycéen avant les recommandations post-bac.

## Objectif produit à garder comme fil conducteur

Un élève s’inscrit dès la Seconde. ORIA conserve les bulletins et les objectifs au fil des années, aide l’élève à progresser avec des actions adaptées et lui permet d’échanger avec un conseiller. L’admission au bac est confirmée par l’administration à partir d’un relevé vérifié. Ce n’est qu’ensuite que le produit ouvre les recommandations de formations post-bac.

## Constats issus du code

### Priorité 1 — Relier les bulletins officiels au suivi et aux recommandations

Le portail envoie les notes dans `evolution_bulletin_history` via [`SchoolController.java`](../../oria-backend-main/src/main/java/tg/edtch/activEducation/evolution/application/controller/SchoolController.java). L’API du suivi, elle, retourne les moyennes depuis `NotesHistorique` dans [`SuiviLyceeService.java`](../../oria-backend-main/src/main/java/tg/edtch/activEducation/profil/domain/service/SuiviLyceeService.java). Le moteur v2 de recommandation construit également son profil à partir de `NotesHistorique` dans [`Recommandation3SignauxServiceImpl.java`](../../oria-backend-main/src/main/java/tg/edtch/activEducation/prediction/application/service/serviceImple/Recommandation3SignauxServiceImpl.java). Aucun rapprochement ou calcul partagé entre ces sources n’a été repéré pendant cette lecture.

**Conséquence possible :** une école peut transmettre des notes officielles qui alimentent le moteur d’évolution, sans que les moyennes affichées dans « Mon suivi ORIA » ou les signaux scolaires du moteur v2 soient mis à jour de la même façon. C’est une piste forte pour expliquer les écarts entre les données attendues et celles que voit l’élève.

**À faire :** choisir une source canonique pour les notes officielles, définir les règles de calcul des moyennes et tendances, puis faire lire cette source au suivi et au moteur de recommandation. Éviter la copie manuelle entre tables. Ajouter une recette de bout en bout : bulletin envoyé par l’établissement → visible dans le suivi → progression recalculée → recommandation mise à jour.

### Priorité 2 — Rendre le programme quotidien réellement progressif

Le suivi fournit deux actions par jour : une consigne de révision qui varie selon le jour de la semaine et un bilan qui reprend l’objectif de métier si celui-ci est renseigné. Un conseiller peut ajouter une action. C’est une bonne base, mais les tâches ne semblent pas encore calculées à partir des matières faibles, de l’évolution des notes, des disponibilités de l’élève ou de la difficulté qu’il a signalée.

**À ajouter :** retour simple après chaque action (« fait », « trop difficile », « besoin d’aide »), plan hebdomadaire adaptable, actions ciblant les lacunes confirmées par les bulletins, et bilan périodique visible par l’élève. Ne pas transformer un échec ou un jour manqué en pénalité.

### Priorité 3 — Terminer le flux opérationnel des écoles partenaires

Le backend possède des mécanismes d’association école–établissement et élève–établissement, et vérifie le périmètre lors de l’envoi d’un bulletin. La liaison d’un compte école et l’inscription d’un élève sont toutefois des opérations d’administration. La recherche dans les pages actuelles du backoffice et du portail n’a pas retrouvé d’écran d’administration pour réaliser ces deux opérations.

**À ajouter :** écrans d’association du compte à une fiche établissement, d’inscription d’élève par année scolaire, d’import contrôlé des bulletins, et journal de correction/renvoi. Rendre les envois répétables sans dupliquer les notes, notamment après une coupure réseau.

### Priorité 4 — Donner des recommandations explicables et vérifiables

Le moteur retourne les scores d’aspiration, de réalité et d’engagement, ainsi qu’une raison de classement. L’écran présente ces scores. Il reste à rendre chaque piste facile à vérifier : source de la fiche, date de vérification, prérequis d’admission, éléments du profil utilisés, données manquantes et niveau d’incertitude. Le score ne doit jamais être présenté comme une garantie d’admission.

**À ajouter :** comparaison de trois formations, signalement d’une fiche périmée et explication « pourquoi cette piste ? ». Mettre à jour en premier les champs qui changent chaque année : dates, frais, concours, pièces à fournir, seuils et liens officiels.

### Priorité 5 — Fiabiliser les données et les opérations avant extension

Les documents précédents identifient déjà des tâches toujours structurantes : contrôle des migrations et du déploiement réel, vérification des comptes à privilèges et des secrets, matrice d’accès aux dossiers, collecte de résultats réels pseudonymisés et validation indépendante du modèle. Le modèle synthétique ne doit pas être interprété comme une mesure de précision réelle au Togo.

**À ajouter :** CI séparée par sous-projet, recette reproductible avec PostgreSQL/Redis/MinIO, journal d’audit des consultations et modifications de dossiers, règles de conservation des documents scolaires, consentement adapté aux élèves mineurs et parcours de suppression/export des données.

## Améliorations produit à planifier ensuite

1. **Vue parent sécurisée** : progression partagée par l’élève, avec consentement clair et visibilité limitée aux informations nécessaires.
2. **Calendrier d’orientation** : échéances des concours, portes ouvertes, inscriptions, bourses et rappels sourcés.
3. **Mode connexion faible** : consultation des dernières fiches et saisie hors ligne des actions, avec synchronisation sans doublons.
4. **Bilan de fin de trimestre** : forces, matières à travailler, progrès depuis le trimestre précédent et prochaine action concrète.
5. **Retour après orientation** : recueillir, avec accord, la formation finalement choisie et les résultats d’admission pour évaluer les recommandations sur des données réelles.

## Ordre conseillé

1. Réconcilier la source des notes officielles et les vues suivi/recommandation.
2. Terminer le flux d’administration des partenariats et inscriptions scolaires.
3. Tester le parcours complet avec des comptes de recette distincts : élève, parent, conseiller, école et administration.
4. Ajouter l’adaptation des actions quotidiennes et les explications des recommandations.
5. Mettre en place la collecte pseudonymisée des résultats réels et une validation du modèle hors échantillon.

Cette revue est une analyse statique du dépôt. Les rapports antérieurs consignent des tests sur des données isolées, mais cette session n’a pas redémarré les services ni rejoué de tests sur l’environnement courant.

## Revue des rôles et du risque d’envoi au mauvais élève — 30 novembre

- Le serveur vérifie déjà qu’un partenaire est associé au même établissement que l’élève inscrit pour l’année scolaire. Un compte école ne peut donc pas simplement changer l’UUID d’établissement pour envoyer un bulletin hors périmètre.
- Le portail demandait toutefois de saisir l’UUID de l’élève à la main et n’affichait pas son identité avant envoi. Une erreur de saisie pouvait viser un autre élève rattaché à la même école.
- Le modèle actuel n’a pas de type d’utilisateur dédié `ECOLE`. L’API d’association ajoute `ROLE_ECOLE` à un utilisateur existant. Il faut éviter qu’un même compte de personnel scolaire conserve également un rôle élève, conseiller ou administrateur ; l’interface React actuelle fonde encore ses sections surtout sur le type d’utilisateur et ne propose pas d’espace école.
- La soumission des bulletins n’a pas de clé d’idempotence dédiée. Une reprise après coupure peut insérer plusieurs fois les mêmes notes.

### Durcissements appliqués dans le dépôt

- Le portail de saisie récupère maintenant la liste des élèves inscrits auprès de l’API, affiche leur nom, niveau et suffixe d’identifiant, demande une confirmation explicite et n’accepte plus la saisie libre de l’identifiant élève.
- L’API du portail ne renvoie que les élèves actifs rattachés au compte école et à l’année demandée. L’établissement servant à enregistrer les notes est désormais dérivé côté serveur pour les comptes école.
- La lecture de la liste et l’envoi de bulletins exigent le rôle `ROLE_ECOLE` ainsi qu’un partenariat actif.
- Une vérification ciblée des rôles du contrôleur est ajoutée à `EvolutionAuthorizationTest`.

### Garde-fous nécessaires avant le pilote d’une école

1. Créer une identité école dédiée, sans rôle élève/conseiller/admin, puis adapter l’authentification et les routes React pour que l’accès école repose sur `ROLE_ECOLE` côté interface et côté API.
2. Ajouter au back-office React une gestion d’administration des partenariats et inscriptions, puis un espace école pour roster, saisie/import, validation et historique.
3. Ajouter un identifiant de soumission idempotent et un journal avec compte auteur, établissement, élève, période, date, corrections et valeurs précédentes.
4. Faire la recette avec deux établissements et plusieurs élèves : mauvais établissement, élève non inscrit, identifiants homonymes, doublon d’envoi, compte désactivé et compte avec rôle inapproprié doivent tous produire le résultat attendu.

La vérification ciblée `./mvnw -DargLine=-javaagent:/home/grace/.m2/repository/org/mockito/mockito-core/5.20.0/mockito-core-5.20.0.jar -Dtest=EvolutionAuthorizationTest test` a réussi (4 tests). Le JavaScript du portail passe `node --check`. Cette validation ne couvre pas encore une base de données réelle, le déploiement du nouveau endpoint, ni l’intégration de l’espace école React.
