# Audit technique d’ORIA

18 novembre 2026 · Revue du dépôt et corrections locales

## À quoi sert ORIA

ORIA accompagne les lycéens togolais de la seconde à la terminale. L’élève suit ses résultats, choisit des actions de progression et échange avec ORIA ou un conseiller. Après confirmation de son admission au bac, il reçoit des pistes de filières fondées sur son parcours. Les parents suivent les élèves qui leur sont rattachés. Les conseillers accompagnent les élèves et les administrateurs maintiennent le référentiel. Le portail de saisie des bulletins alimente le suivi scolaire.

| Composant | Rôle dans le parcours |
| --- | --- |
| API Spring Boot et Java 21 | Authentification, bibliothèque, diagnostics, profils, bulletins, recommandations, rendez-vous et messagerie. PostgreSQL et pgvector stockent les données et les embeddings. Redis et MinIO prennent en charge les sessions, le cache et les fichiers selon le module. |
| Application Flutter | Consultation et parcours des élèves et parents. Le répertoire présent dans ce dépôt est `oria-fronted-main/activ_education/`. |
| Backoffice React et TypeScript | Administration et accompagnement par les conseillers. |
| Portail HTML | Saisie trimestrielle des notes. |
| Scripts Python | Préparation des données, entraînement et évaluation de modèles d’admission. |

Le parcours de référence à valider de bout en bout est **inscription en seconde → suivi, échanges et bulletins → terminale → confirmation du bac → recommandations et comparaison des filières**. Chaque fiche affichée doit indiquer sa provenance et chaque recommandation doit permettre à l’élève de comprendre le rôle de ses intérêts, de ses notes et des prérequis.

## Corrections appliquées

| Priorité | Constat | Correction |
| --- | --- | --- |
| Critique | Le démarrage pouvait créer deux comptes à privilèges élevés avec un mot de passe prédéfini. Une route publique de débogage dérivait également un hash depuis ce mot de passe. | Suppression de la route et de la création du compte de secours. L’amorçage d’un administrateur demande un mot de passe explicite via `APP_ADMIN_DEFAULT_PASSWORD` pour une nouvelle installation. |
| Haute | Quatre routes du profil d’évolution vérifiaient le rôle sans vérifier le rattachement à l’élève désigné. | L’élève accède à son profil, le parent à celui d’un enfant rattaché et le conseiller à celui d’un élève avec lequel il a un rendez-vous terminé. L’administration conserve l’accès. Le rendez-vous terminé sert de règle transitoire en l’absence d’une affectation métier dédiée. |
| Haute | Le contrôleur des bulletins acceptait l’établissement et l’élève déclarés par le client sans vérifier leur lien avec le compte école. La lecture par conseiller était aussi dépourvue de contrôle de périmètre. | Lecture et écriture réservées à l’administration. La sauvegarde des matières s’effectue dans une seule transaction. La réouverture aux établissements nécessite un rattachement vérifiable côté serveur. |
| Haute | Le portail injectait des textes dynamiques dans le HTML et demandait de désactiver la double authentification. | Rendu des messages en texte, jeton de session limité à l’onglet, prise en charge du TOTP et cible API de même origine hors développement local. La validation TOTP accepte les codes à zéro initial et consomme le challenge Redis en une opération. Les filtres HTTP rejettent désormais les comptes locaux inactifs. |
| Haute | Le WebSocket appelait la validation JWT sans utilisateur et tentait d’interpréter un sujet de type e-mail comme UUID. Le relais faisait également confiance au texte et aux identifiants fournis par le client. | L’identité est chargée depuis le compte local. Le relais utilise le message enregistré par REST, vérifie son expéditeur et dérive le destinataire côté serveur. Flutter transmet l’UUID renvoyé par REST et repasse à la relève périodique sur fermeture du canal. |
| Haute | L’hydratation des fiches par pertinence évaluait systématiquement dix positions, alors que le RAG en demandait huit et que d’autres recherches pouvaient renvoyer moins de dix résultats. | Hydratation polymorphe des fiches puis restitution de l’ordre à partir des identifiants, quelle que soit la longueur. |
| Haute | Le Dockerfile de production appelait un wrapper Maven absent de l’étape de build. | Copie du wrapper et de son répertoire de configuration dans l’image de build. |
| Haute | L’entraînement ignorait le CSV préparé par la phase 5 et dépendait d’un chemin absolu propre à une machine. Le CSV réel omet les signaux conversationnels et peut contenir des notes manquantes. | Lecture du CSV transmis, interpréteur Python courant, modèle de base sur variables disponibles, imputation dans le pipeline de validation et sortie isolée dans `models/phase5` avec `results_phase5.json`. |

## Travaux prioritaires

| Priorité | Travail restant | Condition de validation |
| --- | --- | --- |
| P0 | Traiter les comptes d’amorçage déjà présents sur chaque environnement. Vérifier le compte administrateur principal et l’ancien compte de secours, renouveler les mots de passe, désactiver le compte de secours s’il est inutilisé et révoquer les sessions concernées. Contrôler les accès et journaux avec les responsables de l’environnement. | Aucun compte à privilèges ne conserve des identifiants prédéfinis. Un administrateur actif avec TOTP reste disponible. |
| P0 | Examiner la provenance des CSV et documents versionnés dans `donnée/`, des exports d’entraînement et des fichiers de configuration locaux. Restreindre l’accès aux données nominatives et fixer leur durée de rétention, en priorité pour les dossiers d’élèves. | Inventaire des jeux de données, accès et rétention validés. Les fichiers destinés au dépôt ne contiennent que des données publiques, anonymisées ou synthétiques. |
| P0 | Étendre les tests d’autorisation par objet aux documents, fichiers, exports, conversations, rendez-vous et diagnostics. Introduire une affectation vérifiable conseiller–élève avec gestion de la fin de l’accompagnement. | Matrice par rôle et par propriétaire, exécutée contre les endpoints HTTP, couvrant les accès autorisés et interdits. |
| P1 | Rétablir le parcours école avec une identité rattachée à un établissement, une relation d’inscription et une vérification de ces relations avant lecture ou écriture. Valider les UUID et rendre les nouvelles soumissions idempotentes. | Une école peut saisir les notes d’un élève inscrit chez elle. Les requêtes hors périmètre sont rejetées et une soumission répétée ne double pas les notes. |
| P1 | Renforcer le cycle de vie des sessions. Le refresh du backend procède par lecture puis écriture sans verrou explicite. Sa branche de réutilisation révoque les jetons avant de lever une exception dans la même transaction. Le filtre JWT HTTP poursuit la requête quand Redis est indisponible. Le backoffice conserve le refresh token dans le stockage accessible à JavaScript et le WebSocket transporte l’access token dans l’URL. | Tester refresh simultanés, durabilité de la révocation et panne Redis. Protéger le refresh par cookie HttpOnly avec stratégie CSRF adaptée et passer au WebSocket un ticket court à usage unique ou une autre authentification qui exclut le jeton d’accès des URL et journaux. |
| P1 | Exécuter les migrations sur une base vierge et une copie représentative d’une base existante. Flyway coexiste encore avec `ddl-auto=update`. L’état public de santé expose ses détails alors que les indicateurs DB et Redis sont désactivés. | Migrations reproductibles, démarrage avec validation du schéma et signaux de disponibilité cohérents. Vérifier aussi les chemins OpenAPI derrière Nginx. |
| P1 | Ajouter une CI par sous-projet et un inventaire des dépendances Maven, npm, Flutter et Python. Inclure tests d’intégration PostgreSQL, pgvector, Redis, MinIO, audits de dépendances et vérification de l’image de production. | Une régression d’autorisation, de migration, de build ou de dépendance bloque la livraison. Normaliser le chemin Flutter dans les guides internes. |
| P1 | Valider la qualité ML sur des cohortes distinctes par période et par élève si son identifiant est disponible. Vérifier les variables approximées par l’adaptateur et l’écart entre données d’entraînement et d’inférence. Les analyses de sous-groupes de `train_model.py` ajustent et évaluent actuellement sur le même échantillon. | Dataset traçable, métriques sur une population indépendante, calibration et écarts par cohorte documentés, puis validation humaine avant promotion. Les scripts synthétiques et de validation contiennent encore des chemins absolus à rendre portables. |
| P2 | Réduire le gros fichier JavaScript initial du backoffice, traiter les lints Flutter des parcours critiques et vérifier les écrans en réseau lent. | Mesurer le chargement et tester les parcours de connexion, diagnostic et messagerie sur un appareil représentatif. |
| P2 | Pour le produit, afficher les sources et dates des fiches, les prérequis propres aux formations et les raisons principales de chaque recommandation. Permettre à l’élève de comparer plusieurs pistes et de signaler une information obsolète. | Un élève peut expliquer pourquoi deux pistes lui sont proposées, distinguer une condition d’admission d’une estimation et retrouver la source. |

## Déploiement des changements

- Déployer ensemble le backend et l’application Flutter qui utilise le nouveau relais WebSocket. Tester HTTP et WebSocket sur un environnement de recette avec un élève et un conseiller.
- Fournir `APP_ADMIN_DEFAULT_PASSWORD` par le gestionnaire de secrets lors du premier démarrage d’une installation sans compte administrateur. La correction du bootstrap ne change pas les comptes existants.
- Le portail école est accessible aux administrateurs pendant la mise en place du rattachement des établissements. Pour un hébergement distant, servir les pages en HTTPS et acheminer `/api/v1` vers le backend sur la même origine.

## Vérifications réalisées

| Contrôle | Résultat |
| --- | --- |
| Backend Maven | 150 tests réussis sur 151 recensés, avec un test de démarrage déjà désactivé. Les tests incluent cinq cas de régression sur les autorisations et le WebSocket. Mockito a été chargé en agent JVM pour éviter l’auto-attachement indisponible dans le bac à sable. |
| Flutter | Les 22 tests unitaires et de widgets sélectionnés ont réussi. L’analyse Dart a relevé 196 diagnostics de niveau information, sans erreur ni avertissement. Le test API qui requiert un backend actif reste à exécuter. |
| Backoffice | Lint et build de production réussis. Vite signale un fichier JavaScript initial d’environ 1 Mo avant compression. |
| Portail et scripts ML | Syntaxe JavaScript et Python vérifiée. Le portail reste à tester dans un navigateur avec l’API. Le venv local ne contient pas les dépendances Python d’entraînement. |
| Services et dépendances | L’accès au démon Docker est refusé dans cet environnement. L’image de production, les migrations et la recherche en conditions réelles restent à vérifier. L’audit npm hors ligne ne remplace pas une vérification alimentée par une base d’avis à jour. |

## Suivi du 19 novembre — Parcours élève et recommandations

- **Accueil et diagnostic.** Les pistes d’orientation sont accessibles depuis l’accueil bachelier, le résultat du diagnostic et le chat. Le quiz enregistre le résultat puis affiche le bilan sans attendre un fournisseur d’IA. Le niveau peut être corrigé depuis le profil ou les pistes. Le formulaire transmet les champs obligatoires de l’API et revient à l’écran appelant après sauvegarde. Les établissements de l’accueil sont présentés comme des fiches à découvrir. L’ancien pourcentage de correspondance calculé localement a été supprimé.
- **Règles de classement.** Le moteur utilise des fiches publiées reliées au niveau actuel ou au niveau suivant. Pour les fiches historiques post-bac sans correspondance structurée, il prend en compte les prérequis explicites « Bac » ou « Baccalauréat ». En l’absence de résultat RIASEC détaillé, les dimensions reconnues dans un résultat de quiz déjà enregistré peuvent servir de signal d’intérêt. Les données manquantes sont signalées et l’écran propose de les compléter.
- **Critères scolaires.** La dernière moyenne enregistrée est comparée au seuil de moyenne générale de la filière si le catalogue en contient un. En présence de plusieurs entrées pour cette moyenne, le repère le plus exigeant est retenu. Les seuils par matière ne sont pas comparés à la moyenne générale. Le score est un indice d’orientation et les conditions d’admission restent à vérifier auprès de l’établissement.
- **Assistant ORIA.** Le chat reprend les derniers échanges depuis la base et limite la lecture à la session du compte connecté. La génération peut s’appuyer sur le niveau et des fiches du catalogue. Lorsque le fournisseur est indisponible ou dépasse son délai, l’assistant propose les fiches trouvées ou une démarche d’orientation. Groq utilise une tentative avec un délai de lecture de 12 secondes. Ollama dispose par défaut de 15 secondes, configurables avec `OLLAMA_TIMEOUT_SECONDS`. Mentionner un domaine en conversation ne le transforme plus automatiquement en préférence durable.
- **Recette produit.** Vérifier les parcours avec des élèves sans niveau, sans notes, avec un seul intérêt dominant et avec plusieurs niveaux de formation possibles. Vérifier les critères mal libellés ou absents dans les fiches avant d’élargir leur couverture. Prévoir des essais de conversation avec le fournisseur réellement configuré et des utilisateurs représentatifs.

### Résultats de la recette du 19 novembre

- **Backend** — 154 tests réussis, un test de démarrage désactivé, JAR produit. **Flutter** — 22 tests unitaires et de widgets réussis.
- **HTTP sur PostgreSQL/pgvector et Redis isolés** — connexion, réponse ORIA de secours en 17,6 secondes avec un fournisseur de test lent, reprise de l’historique et réponse 404 pour une autre session. Un compte élève a enregistré son niveau puis obtenu la filière de test adaptée. Le brouillon et la fiche d’un niveau supérieur ont été exclus.
- La recette a utilisé des données fictives, un fournisseur local simulé et Flyway désactivé, avec le schéma créé par Hibernate. Elle couvre le fonctionnement HTTP des modifications. Le déploiement existant, les migrations, la qualité du catalogue réel et les réponses du fournisseur de production restent à valider.

## Suivi de la seconde au bac

- L’accueil élève ouvre **Mon suivi ORIA**. Le suivi affiche le niveau, l’objectif déclaré, les moyennes enregistrées par année et deux actions quotidiennes que l’élève peut cocher. Le point du jour ouvre la conversation ORIA, qui conserve ses échanges.
- Après un rendez-vous terminé, l’élève peut donner à un conseiller l’accès à ses moyennes, à son objectif et à ses actions. Le conseiller peut proposer une action dans le dossier du rendez-vous. L’élève peut retirer cet accès. Une consultation du suivi ne donne pas accès à l’historique du chat ORIA.
- L’inscription propose **Lycéen** ou **Bachelier**. Choisir Bachelier ou modifier le niveau scolaire ne valide pas le diplôme. L’élève dépose son relevé. Dans le portail, l’administration le télécharge et confirme l’admission après vérification. Le profil passe alors à **Bachelier** et le moteur classe les filières publiées de première année post-bac.
- La vérification administrative remplace l’ancienne promotion automatique à partir du texte extrait du relevé. Le niveau de la dernière classe est conservé. Le classement combine les intérêts du diagnostic, l’objectif déclaré, les données scolaires disponibles et les signaux de consultation.
- Appliquer la migration `V6__suivi_lycee.sql` sur la base existante lors du déploiement. Vérifier les droits du compartiment de documents réel avec un compte anonyme avant d’utiliser des relevés nominatifs. Les comptes historiques conservent leur niveau et doivent faire confirmer leur bac pour ouvrir les recommandations.

### Recette du suivi de la seconde au bac

- La recette HTTP isolée a créé un compte en seconde, enregistré une moyenne pour chacune des trois classes et confirmé que les moyennes et les actions restent accessibles en terminale. Un autre élève ne peut ni consulter l’historique ni supprimer une note associée à un autre dossier.
- Le conseiller reçoit un refus HTTP 403 avant le partage et après son retrait. Après partage, il peut lire le suivi et transmettre une action que l’élève retrouve dans son programme du jour.
- Le dépôt multipart a créé un relevé avec un UUID public. L’administrateur a téléchargé le PDF et confirmé l’admission. Une tentative de confirmation par l’élève a été refusée. Après confirmation, le compte est passé au statut Bachelier et la filière test a été recommandée.
- La recette a utilisé PostgreSQL et Redis avec des données fictives. Le stockage de fichiers a été simulé et la migration V6 exécutée dans la base isolée. Le déploiement et l’accès au stockage réel restent à vérifier.
