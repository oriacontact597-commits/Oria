# 🗺️ Parcours Utilisateur Détaillé - Plateforme Oria (Version 2.0)

Ce document sert de référence pour le développement et le test de l'expérience utilisateur (UX) sur l'ensemble de l'écosystème Oria.

## 1. L'Étudiant (App Mobile Flutter)

### A. Flux Principal : "De l'Indécision à l'Orientation"
**Déclencheur :** L'élève télécharge l'application pour savoir quoi faire après son cycle actuel.

1. **Onboarding & Identité**
   - `Inscription` $\rightarrow$ `Vérification Email` $\rightarrow$ `Création du Profil`.
   - **Point Critique :** Le profil doit être assez complet pour que l'IA ne donne pas de réponses génériques.

2. **Le Diagnostic (La Fiche)**
   - Remplissage d'un questionnaire dynamique sur les goûts, les notes et les aspirations.
   - **Flux :** Saisie $\rightarrow$ Validation Backend $\rightarrow$ Stockage en base $\rightarrow$ Indexation vectorielle (pour le RAG).

3. **L'Exploration Assistée (Le Chatbot IA)**
   - L'élève pose une question : *"Je suis bon en maths et j'aime le dessin, que faire ?"*
   - **Processus IA :**
     - Recherche de documents similaires dans `pgvector`.
     - Synthèse via le LLM (Groq/Ollama).
     - Réponse personnalisée avec liens vers des établissements réels.

4. **La Prise de Décision**
   - Consultation des fiches établissements $\rightarrow$ Ajout aux favoris $\rightarrow$ Planification d'une visite ou inscription.

### B. Gestion des Erreurs (Edge Cases)
- **Profil Incomplet :** Si l'élève tente de chatter sans avoir rempli sa fiche, l'IA doit poliment le rediriger vers le formulaire de profilage.
- **Pas de résultat correspondant :** Si aucune école ne correspond aux critères, le système propose des filières "alternatives proches" plutôt qu'un message "aucun résultat".
- **Perte de Connexion :** L'application Flutter doit utiliser un cache local pour permettre la consultation des favoris hors ligne.

---

## 2. L'Administrateur (Backoffice React)

### A. Flux de Gestion des Données
**Déclencheur :** Mise à jour annuelle du catalogue des formations.

1. **Cycle de mise à jour :**
   - `Connexion Admin` $\rightarrow$ `Dashboard` $\rightarrow$ `Gestion Établissements`.
   - `Import CSV/JSON` $\rightarrow$ `Validation des champs` $\rightarrow$ `Injection API`.
   - **Point Critique :** Vérification que les UUID de tracking sont préservés pour ne pas briser les liens dans l'app mobile.

2. **Supervision du Système :**
   - Monitoring des logs via l'Actuator Spring Boot.
   - Gestion des rôles : Promouvoir un utilisateur standard en `ROLE_ECOLE`.

---

## 3. Le Représentant d'Établissement (Portail École)

### A. Flux de Communication
**Déclencheur :** L'école ouvre ses inscriptions ou organise une journée portes ouvertes.

1. **Publication d'un Bulletin :**
   - `Authentification` $\rightarrow$ `Rédacteur de Bulletin` $\rightarrow$ `Publication`.
   - **Impact :** Le bulletin est instantanément visible pour les élèves ayant mis cette école en favori ou recherchant cette filière.

---

## 🔄 Diagrammes de Flux Logiques

### Flux de Recommandation IA (RAG)
`Utilisateur (Question)` $\rightarrow$ `API Gateway` $\rightarrow$ `OriaRechercheContexteService` $\rightarrow$ `pgvector (Recherche Similitude)` $\rightarrow$ `LLM (Synthèse)` $\rightarrow$ `Utilisateur (Réponse)`

### Flux d'Authentification & Sécurité
`Client` $\rightarrow$ `JWT Request` $\rightarrow$ `SecurityConfig (Filtre)` $\rightarrow$ `Base de données (Vérification Rôle)` $\rightarrow$ `Accès Autorisé/Refusé`

---

## 🔔 Système de Notifications

| Type | Déclencheur | Canal | Objectif |
| :--- | :--- | :--- | :--- |
| **Info École** | Nouvelle publication de bulletin | Push Notification | Alerter l'élève sur une opportunité. |
| **Rappel Profil** | Profil rempli à < 50% après 3 jours | In-app Banner | Encourager la complétion pour une meilleure IA. |
| **Alerte Admin** | Erreur critique sur l'import de données | Email | Notification immédiate à l'équipe technique. |

---

## 📈 Indicateurs de Succès (KPIs UX)
- **Taux de complétion de la fiche :** % d'utilisateurs qui terminent leur profilage.
- **Taux de conversion IA :** Nombre de clics sur un établissement suggéré par le chatbot.
- **Fréquence de publication :** Nombre de bulletins publiés par école et par mois.
