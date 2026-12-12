package tg.edtch.activEducation.prediction.application.service.serviceImple;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import tg.edtch.activEducation.bibliotheque.domain.entite.FicheFiliere;
import tg.edtch.activEducation.diagnostic.domain.entite.ResultatDiagnostic;
import tg.edtch.activEducation.diagnostic.repository.ResultatDiagnosticRepository;
import tg.edtch.activEducation.diagnostic.repository.SeuilAdmissionRepository;
import tg.edtch.activEducation.bibliotheque.repository.FicheFiliereRepository;
import tg.edtch.activEducation.bibliotheque.domain.repository.NiveauFiliereRepository;
import tg.edtch.activEducation.prediction.application.dto.FiliereScoreeResponse;
import tg.edtch.activEducation.prediction.application.dto.ProfilEleve;
import tg.edtch.activEducation.prediction.application.dto.Recommandation3SignauxResponse;
import tg.edtch.activEducation.prediction.application.service.Recommandation3SignauxService;
import tg.edtch.activEducation.prediction.domain.config.PredictionProperties;
import tg.edtch.activEducation.prediction.domain.entite.EngagementSignal;
import tg.edtch.activEducation.prediction.domain.repository.EngagementSignalRepository;
import tg.edtch.activEducation.prediction.domain.service.NoteTrajectoireService;
import tg.edtch.activEducation.prediction.domain.util.ProfilFiliereRiasecCatalog;
import tg.edtch.activEducation.profil.domain.entite.Eleve;
import tg.edtch.activEducation.profil.domain.entite.NotesHistorique;
import tg.edtch.activEducation.profil.domain.enums.NiveauScolaire;
import tg.edtch.activEducation.profil.domain.repository.NotesHistoriqueRepository;
import tg.edtch.activEducation.profil.repository.EleveRepository;
import tg.edtch.activEducation.riasec.domain.entite.TestRIASECResultat;
import tg.edtch.activEducation.riasec.repository.TestRIASECResultatRepository;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

/** Classe les filières de première année après confirmation du bac. */
@Service
@RequiredArgsConstructor
@Slf4j
@Transactional(readOnly = true)
public class Recommandation3SignauxServiceImpl implements Recommandation3SignauxService {

    private final EleveRepository eleveRepository;
    private final TestRIASECResultatRepository riasecRepository;
    private final NotesHistoriqueRepository notesRepository;
    private final NiveauFiliereRepository niveauFiliereRepository;
    private final FicheFiliereRepository ficheFiliereRepository;
    private final EngagementSignalRepository engagementRepository;
    private final NoteTrajectoireService trajectoireService;
    private final PredictionProperties properties;
    private final ResultatDiagnosticRepository diagnosticRepository;
    private final SeuilAdmissionRepository seuilAdmissionRepository;

    @Override
    public Recommandation3SignauxResponse recommander(UUID eleveTrackingId) {
        // 1) Profil élève
        Eleve eleve = eleveRepository.findByTrackingId(eleveTrackingId)
                .orElseThrow(() -> new NoSuchElementException("Élève introuvable : " + eleveTrackingId));
        ProfilEleve profil = construireProfilEleve(eleve);
        log.debug("Profil élève {} : niveau={}, riasec={}, noteActuelle={}, confiance={}",
                eleveTrackingId, profil.getNiveau(), profil.getRiasec(),
                profil.getNoteActuelle(), profil.getConfianceTrajectoire());

        // 2) Les filières post-bac sont réservées aux élèves admis.
        List<FicheFiliere> candidates = eleve.getBacConfirmeLe() == null ? List.of() : candidatsPostBac();

        if (candidates.isEmpty()) {
            log.debug("Aucune filière candidate pour l’élève {}", eleveTrackingId);
            return Recommandation3SignauxResponse.builder()
                    .eleveTrackingId(eleveTrackingId)
                    .top(List.of())
                    .poidsAspiration(properties.getPoidsAspiration())
                    .poidsRealite(properties.getPoidsRealite())
                    .poidsEngagement(properties.poidsEngagementEffectif())
                    .decouvertesAjoutees(0)
                    .profil(profil)
                    .build();
        }

        // 3) Engagement : index par ficheId pour éviter N+1
        Map<Long, EngagementSignal> engagementParFiche = indexerEngagement(
                profil.getEleveId());

        Map<Long, BigDecimal> seuils = seuilAdmissionRepository.trouverSeuilsGeneraux(
                        candidates.stream().map(FicheFiliere::getId).toList()).stream()
                .collect(Collectors.toMap(SeuilAdmissionRepository.SeuilGeneral::getFiliereId,
                        seuil -> BigDecimal.valueOf(seuil.getMinimum())));
        // 4) Scoring de toutes les candidates
        List<FiliereScoreeResponse> scorees = new ArrayList<>(candidates.size());
        for (FicheFiliere fiche : candidates) {
            boolean correspondObjectif = correspondObjectif(profil.getObjectif(), fiche);
            BigDecimal aspiration = calculerAspiration(profil, fiche);
            if (correspondObjectif) {
                aspiration = aspiration.add(new BigDecimal("0.150")).min(BigDecimal.ONE);
            }
            BigDecimal seuil = seuils.get(fiche.getId());
            BigDecimal realite = calculerRealite(profil, seuil);
            BigDecimal engagement = calculerEngagement(engagementParFiche.get(fiche.getId()));
            BigDecimal finalScore = combiner(aspiration, realite, engagement);

            scorees.add(FiliereScoreeResponse.builder()
                    .trackingId(fiche.getTrackingId())
                    .titre(fiche.getTitre())
                    .domaine(fiche.getDomaine())
                    .duree(fiche.getDuree())
                    .scoreAspiration(aspiration)
                    .scoreRealite(realite)
                    .scoreEngagement(engagement)
                    .scoreFinal(finalScore)
                    .estDecouverte(false)
                    .raisonClassement(genererRaison(profil, aspiration, engagement, fiche.getNiveauRequis(), seuil, correspondObjectif))
                    .build());
        }

        // 5) Top N
        scorees.sort(Comparator.comparing(FiliereScoreeResponse::getScoreFinal,
                Comparator.reverseOrder()).thenComparing(FiliereScoreeResponse::getTitre)
                .thenComparing(FiliereScoreeResponse::getTrackingId));

        int limite = Math.max(0, properties.getTopN());
        List<FiliereScoreeResponse> decouvertes = profil.getProfilDecouvert() == null
                ? List.of()
                : selectionnerDecouvertes(scorees, limite, Math.min(limite, Math.max(0, properties.getDecouvertesMin())));
        for (FiliereScoreeResponse d : decouvertes) {
            d.setEstDecouverte(true);
            d.setRaisonClassement("Piste à explorer : intérêts compatibles et peu de consultations.");
        }

        var top = new ArrayList<>(scorees.subList(0, Math.min(scorees.size(), limite - decouvertes.size())));
        top.addAll(decouvertes);

        return Recommandation3SignauxResponse.builder()
                .eleveTrackingId(eleveTrackingId)
                .top(top)
                .poidsAspiration(properties.getPoidsAspiration())
                .poidsRealite(properties.getPoidsRealite())
                .poidsEngagement(properties.poidsEngagementEffectif())
                .decouvertesAjoutees(decouvertes.size())
                .profil(profil)
                .build();
    }

    // ─────────────────────────────────────────────────────────────────────
    // Construction du profil élève
    // ─────────────────────────────────────────────────────────────────────

    private static double normaliserRiasec(Integer scoreBrut) {
        if (scoreBrut == null) return 0.5;
        return Math.min(1.0, Math.max(0.0, scoreBrut / 30.0));
    }

    private ProfilEleve construireProfilEleve(Eleve eleve) {
        UUID eleveTrackingId = eleve.getTrackingId();

        // RIASEC : dernier test
        Optional<TestRIASECResultat> dernierRiasec = riasecRepository
                .findByEleveTrackingIdOrderByDatePassationDesc(eleveTrackingId.toString())
                .stream().findFirst();

        List<Double> riasec6;
        String profilDecouvert = null;
        if (dernierRiasec.isPresent()) {
            TestRIASECResultat t = dernierRiasec.get();
            riasec6 = List.of(
                    normaliserRiasec(t.getScoreRealiste()),
                    normaliserRiasec(t.getScoreInvestigateur()),
                    normaliserRiasec(t.getScoreArtistique()),
                    normaliserRiasec(t.getScoreSocial()),
                    normaliserRiasec(t.getScoreEntreprenant()),
                    normaliserRiasec(t.getScoreConventionnel())
            );
            profilDecouvert = t.getCodeProfil();
        } else {
            String diagnostic = diagnosticRepository.findFirstByEleveTrackingIdOrderByDatePassageDesc(eleveTrackingId)
                    .map(ResultatDiagnostic::getProfilDecouvert).orElse("");
            List<String> dimensions = List.of("Réaliste", "Investigateur", "Artistique",
                    "Social", "Entreprenant", "Conventionnel");
            if (diagnostic.startsWith("Profil ")) {
                List<String> dominantes = List.of(diagnostic.substring(7).split(" - "));
                riasec6 = dimensions.stream().map(d -> dominantes.contains(d) ? 1.0 : 0.0).toList();
                if (riasec6.stream().anyMatch(score -> score > 0)) {
                    profilDecouvert = diagnostic;
                }
            } else {
                riasec6 = List.of();
            }
        }

        // Notes : 3 dernières moyennes générales (ordre DESC → on inverse)
        List<NotesHistorique> notes = notesRepository
                .findByEleveIdAndEstMoyenneGeneraleTrueOrderByAnneeScolaireDesc(eleve.getId());
        List<BigDecimal> notesCroissant = notes.stream()
                .sorted(Comparator.comparing(NotesHistorique::getAnneeScolaire))
                .map(NotesHistorique::getMoyenne)
                .collect(Collectors.toList());

        NoteTrajectoireService.Trajectoire traj = trajectoireService.calculer(notesCroissant);

        return ProfilEleve.builder()
                .eleveId(eleve.getId())
                .trackingId(eleve.getTrackingId())
                .niveau(eleve.getNiveau() != null ? eleve.getNiveau().name() : null)
                .profilDecouvert(profilDecouvert)
                .objectif(eleve.getMetierSouhaite())
                .riasec(riasec6)
                .noteActuelle(traj.noteActuelle())
                .noteExtrapolée(traj.noteExtrapolée())
                .pente(traj.pente())
                .confianceTrajectoire(traj.confiance())
                .build();
    }

    // ─────────────────────────────────────────────────────────────────────
    // Candidats selon le niveau scolaire
    // ─────────────────────────────────────────────────────────────────────

    private List<FicheFiliere> candidatsPostBac() {
        Set<Long> ficheIds = new HashSet<>();
        niveauFiliereRepository.findByNiveau(NiveauScolaire.BAC_1)
                .forEach(m -> ficheIds.add(m.getFicheFiliere().getId()));
        List<FicheFiliere> publiees = ficheIds.isEmpty() ? List.of()
                : ficheFiliereRepository.findAllById(ficheIds).stream()
                        .filter(fiche -> Boolean.TRUE.equals(fiche.getEstPublie())).toList();
        if (!publiees.isEmpty()) {
            return publiees;
        }
        // Fiches historiques sans correspondance structurée, avec prérequis explicite du bac.
        return ficheFiliereRepository.findByNiveauRequisContainingIgnoreCaseAndEstPublieTrue("bac").stream()
                .filter(fiche -> fiche.getNiveauRequis() != null
                        && fiche.getNiveauRequis().strip().matches("(?iu)(bac|baccalauréat|baccalaureat)"))
                .toList();
    }

    private Map<Long, EngagementSignal> indexerEngagement(Long eleveId) {
        return engagementRepository.findByEleveIdAndFicheType(eleveId, EngagementSignal.TypeFiche.FILIERE)
                .stream().collect(Collectors.toMap(EngagementSignal::getFicheId, s -> s, (a, b) -> a));
    }

    private BigDecimal calculerEngagement(EngagementSignal signal) {
        if (signal == null) {
            return BigDecimal.ZERO;
        }
        // Formule : 0.1·consultations (cap 5) + 0.5·enFavori + 0.3·similaire_recherche
        double consultations = Math.min(5, signal.getNbConsultations() != null
                ? signal.getNbConsultations() : 0);
        double enFavori = Boolean.TRUE.equals(signal.getEnFavori()) ? 1.0 : 0.0;
        double similaire = signal.getScoreSimilariteRecherche() != null
                ? signal.getScoreSimilariteRecherche().doubleValue() : 0.0;
        double raw = 0.1 * consultations + 0.5 * enFavori + 0.3 * similaire;
        double sature = 1.0 - Math.exp(-raw); // sigmoid-like
        return BigDecimal.valueOf(Math.min(1.0, Math.max(0.0, sature)))
                .setScale(3, RoundingMode.HALF_UP);
    }

    // ─────────────────────────────────────────────────────────────────────
    // Aspiration (cosinus RIASEC)
    // ─────────────────────────────────────────────────────────────────────

    BigDecimal calculerAspiration(ProfilEleve profil, FicheFiliere fiche) {
        if (profil.getProfilDecouvert() == null) {
            return new BigDecimal("0.500");
        }
        double[] profilFiliere = ProfilFiliereRiasecCatalog.profilPour(fiche.getTitre());
        return cosinusSimilitude(profil.getRiasec(), profilFiliere);
    }

    private boolean correspondObjectif(String objectif, FicheFiliere fiche) {
        if (objectif == null || objectif.isBlank()) {
            return false;
        }
        String catalogue = normaliserTexte(String.join(" ",
                java.util.Objects.toString(fiche.getTitre(), ""),
                java.util.Objects.toString(fiche.getDomaine(), ""),
                java.util.Objects.toString(fiche.getDebouchesMetiers(), "")));
        Set<String> termesCatalogue = new HashSet<>(List.of(catalogue.split(" ")));
        return java.util.Arrays.stream(normaliserTexte(objectif).split(" "))
                .filter(terme -> terme.length() >= 5)
                .filter(terme -> !Set.of("devenir", "aimerais", "voudrais", "travailler", "domaine").contains(terme))
                .anyMatch(termesCatalogue::contains);
    }

    private String normaliserTexte(String valeur) {
        return java.text.Normalizer.normalize(valeur.toLowerCase(java.util.Locale.ROOT), java.text.Normalizer.Form.NFD)
                .replaceAll("\\p{M}", "")
                .replaceAll("[^a-z0-9]+", " ").strip();
    }

    /**
     * Similarité cosinus entre deux vecteurs.
     * Si l'un des vecteurs est nul, retourne 0.
     */
    static BigDecimal cosinusSimilitude(List<Double> a, double[] b) {
        if (a == null || b == null || a.size() != 6) {
            return BigDecimal.ZERO;
        }
        double dot = 0, normA = 0, normB = 0;
        for (int i = 0; i < 6; i++) {
            dot += a.get(i) * b[i];
            normA += a.get(i) * a.get(i);
            normB += b[i] * b[i];
        }
        if (normA == 0 || normB == 0) {
            return BigDecimal.ZERO;
        }
        double sim = dot / (Math.sqrt(normA) * Math.sqrt(normB));
        return BigDecimal.valueOf(Math.max(0.0, Math.min(1.0, sim)))
                .setScale(3, RoundingMode.HALF_UP);
    }

    // ─────────────────────────────────────────────────────────────────────
    // Réalité (notes vs seuil d'admission)
    // ─────────────────────────────────────────────────────────────────────

    BigDecimal calculerRealite(ProfilEleve profil, BigDecimal seuil) {
        BigDecimal note = profil.getNoteActuelle();
        BigDecimal repere = seuil == null ? properties.getSeuilAdmissionDefaut() : seuil;
        if (note == null || repere == null || repere.signum() <= 0) {
            return new BigDecimal("0.500");
        }
        return note.divide(repere, 3, RoundingMode.HALF_UP).max(BigDecimal.ZERO).min(BigDecimal.ONE);
    }

    // ─────────────────────────────────────────────────────────────────────
    // Combinaison pondérée
    // ─────────────────────────────────────────────────────────────────────

    BigDecimal combiner(BigDecimal aspiration, BigDecimal realite, BigDecimal engagement) {
        BigDecimal pa = properties.getPoidsAspiration();
        BigDecimal pr = properties.getPoidsRealite();
        BigDecimal pe = properties.poidsEngagementEffectif(); // plafond appliqué
        BigDecimal s = aspiration.multiply(pa)
                .add(realite.multiply(pr))
                .add(engagement.multiply(pe));
        return s.setScale(3, RoundingMode.HALF_UP);
    }

    // ─────────────────────────────────────────────────────────────────────
    // Découvertes
    // ─────────────────────────────────────────────────────────────────────

    private List<FiliereScoreeResponse> selectionnerDecouvertes(
            List<FiliereScoreeResponse> scorees,
            int topN,
            int nb) {
        if (scorees.size() <= topN) {
            return List.of();
        }
        // Hors top N, on prend celles avec score_aspiration >= 0.6 ET
        // score_engagement <= 0.1 (= peu consultées mais bon profil)
        return scorees.stream()
                .skip(topN)
                .filter(s -> s.getScoreAspiration() != null
                          && s.getScoreAspiration().doubleValue() >= 0.6)
                .filter(s -> s.getScoreEngagement() != null
                          && s.getScoreEngagement().doubleValue() <= 0.1)
                .limit(nb)
                .collect(Collectors.toList());
    }

    // ─────────────────────────────────────────────────────────────────────
    // Explication textuelle
    // ─────────────────────────────────────────────────────────────────────

    private String genererRaison(ProfilEleve profil, BigDecimal aspiration, BigDecimal engagement,
                                 String niveauRequis, BigDecimal seuil, boolean correspondObjectif) {
        var raisons = new ArrayList<String>();
        if (profil.getProfilDecouvert() == null) {
            raisons.add("Diagnostic d’intérêts à compléter.");
        } else if (aspiration.doubleValue() >= 0.6) {
            raisons.add("Piste cohérente avec tes intérêts.");
        }
        if (profil.getNoteActuelle() == null) {
            raisons.add("Moyenne scolaire manquante.");
        } else if (seuil != null) {
            String valeur = seuil.stripTrailingZeros().toPlainString();
            raisons.add("Repère du catalogue : moyenne générale de " + valeur + "/20.");
        } else {
            raisons.add("Repère scolaire général, sans seuil vérifié pour cette filière.");
        }
        if (correspondObjectif) {
            raisons.add("Cette fiche rejoint ton objectif déclaré.");
        }
        if (engagement.signum() > 0) {
            raisons.add("Tes consultations ou favoris ont contribué au classement.");
        }
        if (niveauRequis != null && !niveauRequis.isBlank()) {
            raisons.add("Niveau indiqué : " + niveauRequis + ".");
        }
        raisons.add("Conditions d’admission à vérifier auprès de l’établissement.");
        return String.join(" ", raisons);
    }
}
