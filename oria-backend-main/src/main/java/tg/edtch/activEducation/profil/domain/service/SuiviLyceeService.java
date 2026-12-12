package tg.edtch.activEducation.profil.domain.service;

import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import tg.edtch.activEducation.accompagnement.domain.entite.RendezVous.StatutRendezVous;
import tg.edtch.activEducation.accompagnement.repository.RendezVousRepository;
import tg.edtch.activEducation.profil.domain.entite.Document;
import tg.edtch.activEducation.profil.domain.entite.Eleve;
import tg.edtch.activEducation.profil.domain.entite.NotesHistorique;
import tg.edtch.activEducation.profil.domain.enums.TypeApprenant;
import tg.edtch.activEducation.profil.domain.repository.NotesHistoriqueRepository;
import tg.edtch.activEducation.profil.repository.DocumentRepository;
import tg.edtch.activEducation.profil.repository.EleveRepository;
import tg.edtch.activEducation.shared.minio.service.MinioService;
import tg.edtch.activEducation.shared.minio.enums.FileType;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class SuiviLyceeService {
    private static final ZoneId TOGO = ZoneId.of("Africa/Lome");
    private static final List<String> ACTIONS = List.of("REVISION", "BILAN", "CONSEIL");

    private final EleveRepository eleves;
    private final DocumentRepository documents;
    private final NotesHistoriqueRepository notes;
    private final JdbcTemplate jdbc;
    private final MinioService stockage;
    private final RendezVousRepository rendezVous;

    @Transactional(readOnly = true)
    public Suivi consulter(UUID id) {
        Eleve eleve = trouverEleve(id);
        LocalDate jour = LocalDate.now(TOGO);
        List<String> cochees = jdbc.queryForList("""
                select action from suivi_actions_quotidiennes where eleve_id = ? and jour = ?
                """, String.class, eleve.getId(), jour);
        List<Moyenne> moyennes = notes.findByEleveIdAndEstMoyenneGeneraleTrueOrderByAnneeScolaireDesc(eleve.getId())
                .stream().map(this::moyenne).toList();
        String objectif = eleve.getMetierSouhaite();
        String bilan = objectif == null || objectif.isBlank()
                ? "Dis à ORIA ce qui t’a intéressé aujourd’hui et ce qui t’a posé problème."
                : "Note une chose apprise aujourd’hui et demande à ORIA comment elle peut t’aider à devenir " + objectif + ".";
        String revision = switch (jour.getDayOfWeek()) {
            case MONDAY, THURSDAY -> "Choisis une notion difficile, révise-la 20 minutes, puis refais un exercice.";
            case TUESDAY, FRIDAY -> "Reprends un devoir corrigé et explique par écrit une erreur et sa correction.";
            case WEDNESDAY, SATURDAY -> "Explique à voix haute une notion étudiée cette semaine, puis vérifie tes hésitations.";
            case SUNDAY -> "Fais le bilan de ta semaine et choisis deux moments de révision pour la prochaine.";
        };
        List<Action> actions = new java.util.ArrayList<>();
        actions.add(new Action("REVISION", revision, cochees.contains("REVISION")));
        actions.add(new Action("BILAN", bilan, cochees.contains("BILAN")));
        conseil(eleve.getId(), jour).forEach(conseil -> actions.add(
                new Action("CONSEIL", conseil, cochees.contains("CONSEIL"))));
        Long joursActifs = jdbc.queryForObject(
                "select count(distinct jour) from suivi_actions_quotidiennes where eleve_id = ?",
                Long.class, eleve.getId());
        boolean releveDepose = documents.existsByEleveIdAndTypeDocumentAndDescription(
                eleve.getId(), Document.TypeDocument.RELEVE_NOTES, "Demande de vérification du bac");
        return new Suivi(eleve.getNiveau() == null ? null : eleve.getNiveau().getLabel(), objectif, jour,
                eleve.getBacConfirmeLe(), releveDepose, joursActifs, actions, moyennes);
    }

    private List<String> conseil(Long id, LocalDate jour) {
        return jdbc.queryForList("select conseil from suivi_conseils_quotidiens where eleve_id = ? and jour = ?",
                String.class, id, jour);
    }

    @Transactional
    public void proposerConseil(UUID id, UUID conseiller, String conseil) {
        int modifie = jdbc.update("""
                insert into suivi_conseils_quotidiens (eleve_id, jour, conseiller_tracking_id, conseil)
                values (?, ?, ?, ?) on conflict (eleve_id, jour) do update set conseil = excluded.conseil
                where suivi_conseils_quotidiens.conseiller_tracking_id = excluded.conseiller_tracking_id
                    and not exists (select 1 from suivi_actions_quotidiennes a
                        where a.eleve_id = excluded.eleve_id and a.jour = excluded.jour and a.action = 'CONSEIL')
                """, trouverEleve(id).getId(), LocalDate.now(TOGO), conseiller, conseil.strip());
        if (modifie == 0) {
            throw new IllegalArgumentException("Un autre conseiller a déjà ajouté une action, ou l’élève l’a terminée.");
        }
    }

    @Transactional
    public void cocher(UUID id, LocalDate jour, String action, boolean terminee) {
        if (!ACTIONS.contains(action) || !LocalDate.now(TOGO).equals(jour)) {
            throw new IllegalArgumentException("Cette action ne correspond pas au programme du jour.");
        }
        Long eleveId = trouverEleve(id).getId();
        if ("CONSEIL".equals(action) && conseil(eleveId, jour).isEmpty()) {
            throw new IllegalArgumentException("Aucune action du conseiller pour ce jour.");
        }
        if (terminee) {
            jdbc.update("""
                    insert into suivi_actions_quotidiennes (eleve_id, jour, action)
                    values (?, ?, ?) on conflict do nothing
                    """, eleveId, jour, action);
        } else {
            jdbc.update("delete from suivi_actions_quotidiennes where eleve_id = ? and jour = ? and action = ?",
                    eleveId, jour, action);
        }
    }

    @Transactional
    public void confirmerBac(UUID id, UUID documentId) {
        Eleve eleve = trouverEleve(id);
        Document document = trouverReleve(eleve, documentId);
        if (eleve.getBacConfirmeLe() == null) {
            eleve.setBacConfirmeLe(Instant.now());
            eleve.setBacDocumentTrackingId(document.getTrackingId());
            eleve.setTypeApprenant(TypeApprenant.BACHELIER);
        }
    }

    @Transactional(readOnly = true)
    public byte[] lireReleve(UUID id, UUID documentId) {
        Document document = trouverReleve(trouverEleve(id), documentId);
        String nom = stockage.extractFileNameFromUrl(document.getUrlFichier());
        return stockage.getFileContentAsBytes(nom, FileType.DOCUMENT);
    }

    private Document trouverReleve(Eleve eleve, UUID id) {
        return documents.findByTrackingId(id)
                .filter(d -> d.getEleve().getId().equals(eleve.getId()))
                .filter(d -> d.getTypeDocument() == Document.TypeDocument.RELEVE_NOTES)
                .orElseThrow(() -> new IllegalArgumentException("Choisis un relevé de notes de cet élève."));
    }

    @Transactional(readOnly = true)
    public Partage consulterPartage(UUID id) {
        Eleve eleve = trouverEleve(id);
        var possibles = rendezVous.findByEleveTrackingIdAndStatutOrderByDateHeurePrevueDesc(id, StatutRendezVous.TERMINE)
                .stream().map(rdv -> rdv.getConseiller())
                .map(c -> new Conseiller(c.getTrackingId(), c.getPrenom() + " " + c.getNom()))
                .distinct().toList();
        return new Partage(eleve.getSuiviConseillerTrackingId(), possibles);
    }

    @Transactional
    public void partager(UUID id, UUID conseillerId) {
        Eleve eleve = trouverEleve(id);
        if (conseillerId != null && !rendezVous.existsByEleveTrackingIdAndConseillerTrackingIdAndStatut(
                id, conseillerId, StatutRendezVous.TERMINE)) {
            throw new IllegalArgumentException("Choisis un conseiller que tu as rencontré.");
        }
        eleve.setSuiviConseillerTrackingId(conseillerId);
    }

    @Transactional(readOnly = true)
    public boolean estConseillerAutorise(UUID id, UUID conseillerId) {
        return conseillerId != null && eleves.findByTrackingId(id)
                .map(eleve -> conseillerId.equals(eleve.getSuiviConseillerTrackingId())).orElse(false);
    }

    @Transactional(readOnly = true)
    public boolean bacConfirme(UUID id) {
        return trouverEleve(id).getBacConfirmeLe() != null;
    }

    private Eleve trouverEleve(UUID id) {
        return eleves.findByTrackingId(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Élève introuvable."));
    }

    private Moyenne moyenne(NotesHistorique note) {
        return new Moyenne(note.getAnneeScolaire(), note.getClasse(), note.getMoyenne());
    }

    public record Suivi(String niveau, String objectif, LocalDate jour, Instant bacConfirmeLe,
                        boolean releveDepose, long joursActifs, List<Action> actions, List<Moyenne> moyennes) {}
    public record Action(String code, String texte, boolean terminee) {}
    public record Partage(UUID conseillerActuel, List<Conseiller> conseillers) {}
    public record Conseiller(UUID trackingId, String nom) {}
    public record Moyenne(String annee, String classe, BigDecimal valeur) {}
}
