# 📝 User Stories - Plateforme Oria

Ce document détaille les fonctionnalités attendues sous forme d'histoires utilisateur, servant de base pour le backlog de développement.

## 🎓 Module Étudiant (App Mobile)

### Profilage & Onboarding

- **US.1** : En tant que **nouvel utilisateur**, je veux **créer un compte avec mon email** afin d'accéder à mon espace personnel.
- **US.2** : En tant qu'**élève**, je veux **remplir ma fiche d'orientation (goûts, notes, centres d'intérêt)** afin que le système puisse me proposer des recommandations personnalisées.
- **US.3** : En tant qu'**élève**, je veux **pouvoir modifier mon profil à tout moment** afin de mettre à jour mes aspirations professionnelles.

### Orientation & IA

- **US.4** : En tant qu'**élève**, je veux **poser des questions en langage naturel à un chatbot** afin d'obtenir des conseils d'orientation instantanés.
- **US.5** : En tant qu'**élève**, je veux que **les réponses de l'IA soient basées sur des établissements réels** afin d'avoir des pistes concrètes et vérifiables.
- **US.6** : En tant qu'**élève**, je veux **rechercher un établissement par nom ou par filière** afin de trouver rapidement une école spécifique.

### Suivi & Engagement

- **US.7** : En tant qu'**élève**, je veux **ajouter des écoles à mes favoris** afin de les retrouver facilement plus tard.
- **US.8** : En tant qu'**élève**, je veux **recevoir une notification quand une école de mes favoris publie un bulletin** afin de ne rater aucune date limite d'inscription.

---

## 🛠️ Module Administration (Backoffice)

### Gestion du Catalogue

- **US.9** : En tant qu'**administrateur**, je veux **ajouter ou modifier un établissement dans la base de données** afin que le catalogue reste à jour.
- **US.10** : En tant qu'**administrateur**, je veux **importer massivement des données de formation via un fichier** afin de gagner du temps lors de la mise à jour annuelle.
- **US.11** : En tant qu'**administrateur**, je veux **valider et publier les fiches métiers** afin de garantir la qualité des informations diffusées aux élèves.

### Gestion des Accès

- **US.12** : En tant qu'**administrateur**, je veux **attribuer le rôle `ROLE_ECOLE` à un utilisateur** afin de lui permettre de gérer sa propre page établissement.
- **US.13** : En tant qu'**administrateur**, je veux **consulter les logs d'erreurs du système** afin d'identifier et de corriger rapidement les bugs techniques.

---

## 🏫 Module Établissement (Portail École)

### Communication & Visibilité

- **US.14** : En tant que **représentant d'école**, je veux **rédiger et publier un bulletin d'information** afin d'informer les futurs étudiants sur nos actualités.
- **US.15** : En tant que **représentant d'école**, je veux **mettre à jour les critères d'admission de mes filières** afin que les élèves sachent s'ils sont éligibles.
- **US.16** : En tant que **représentant d'école**, je veux **modifier les informations de contact de mon établissement** afin d'être facilement joignable.

---

## 🛡️ Critères d'Acceptation Généraux (DoD - Definition of Done)

Pour chaque User Story, le développement est considéré comme terminé si :

1. **Le Backend** expose l'endpoint API correspondant avec la sécurité appropriée (`@PreAuthorize`).
2. **Le Frontend** (Flutter ou React) intègre l'interface utilisateur et gère les états (chargement, succès, erreur).
3. **La donnée** est correctement persistée dans PostgreSQL.
4. **Le test** unitaire ou d'intégration est passé (ex: `mvn test` ou `flutter test`).
