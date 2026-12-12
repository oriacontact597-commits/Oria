package tg.edtch.activEducation.evolution.application.service;

import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import tg.edtch.activEducation.bibliotheque.repository.FicheEtablissementRepository;
import tg.edtch.activEducation.profil.domain.entite.CompteEcole;
import tg.edtch.activEducation.profil.repository.EleveRepository;
import tg.edtch.activEducation.profil.repository.CompteEcoleRepository;
import tg.edtch.activEducation.profil.repository.UtilisateurRepository;
import tg.edtch.activEducation.profil.repository.RoleRepository;
import tg.edtch.activEducation.profil.domain.enums.RoleNom;

import java.util.UUID;

@Service
@RequiredArgsConstructor
public class SchoolPartnershipService {
    private final JdbcTemplate jdbc;
    private final FicheEtablissementRepository etablissements;
    private final UtilisateurRepository utilisateurs;
    private final EleveRepository eleves;
    private final CompteEcoleRepository comptesEcoles;
    private final RoleRepository roles;
    private final PasswordEncoder passwordEncoder;

    public boolean estPartenaire(UUID accountId) {
        return accountId != null
                && utilisateurs.findByTrackingId(accountId)
                .filter(CompteEcole.class::isInstance)
                .filter(account -> Boolean.TRUE.equals(account.getEstActif()))
                .filter(account -> account.getRoles().stream()
                        .anyMatch(role -> role.getNom() == RoleNom.ROLE_ECOLE))
                .isPresent()
                && etablissement(accountId) != null;
    }

    public UUID etablissement(UUID accountId) {
        return jdbc.queryForList("select establishment_id from school_partners where account_id = ?",
                UUID.class, accountId).stream().findFirst().orElse(null);
    }

    public void autoriser(UUID accountId, UUID establishmentId) {
        verifierEtablissement(establishmentId);
        var account = utilisateurs.findByTrackingId(accountId)
                .orElseThrow(() -> new IllegalArgumentException("Compte école introuvable."));
        if (!(account instanceof CompteEcole)) {
            throw new IllegalArgumentException("Un compte scolaire dédié est requis.");
        }
        var schoolRole = roles.findByNom(RoleNom.ROLE_ECOLE)
                .orElseThrow(() -> new IllegalStateException("Rôle école non initialisé."));
        if (account.getRoles().stream().noneMatch(role -> role.getNom() == RoleNom.ROLE_ECOLE)) {
            account.getRoles().add(schoolRole);
        }
        account.setEstActif(true);
        utilisateurs.save(account);
        jdbc.update("""
                insert into school_partners (account_id, establishment_id) values (?, ?)
                on conflict (account_id) do update set establishment_id = excluded.establishment_id
                """, accountId, establishmentId);
    }

    public void retirer(UUID accountId) {
        jdbc.update("delete from school_partners where account_id = ?", accountId);
        utilisateurs.findByTrackingId(accountId).ifPresent(account -> {
            account.getRoles().removeIf(role -> role.getNom() == RoleNom.ROLE_ECOLE);
            account.setEstActif(false);
            utilisateurs.save(account);
        });
    }

    public CompteEcole creerCompteEcole(String email, String prenom, String nom, String motDePasse,
                                         UUID establishmentId) {
        verifierEtablissement(establishmentId);
        if (utilisateurs.existsByEmail(email)) {
            throw new IllegalArgumentException("Un compte utilise déjà cette adresse e-mail.");
        }
        var role = roles.findByNom(RoleNom.ROLE_ECOLE)
                .orElseThrow(() -> new IllegalStateException("Rôle école non initialisé."));
        CompteEcole compte = CompteEcole.builder()
                .email(email.strip().toLowerCase(java.util.Locale.ROOT))
                .prenom(prenom.strip())
                .nom(nom.strip())
                .motDePasseHash(passwordEncoder.encode(motDePasse))
                .estActif(true)
                .build();
        compte.getRoles().add(role);
        CompteEcole saved = comptesEcoles.save(compte);
        jdbc.update("insert into school_partners (account_id, establishment_id) values (?, ?)",
                saved.getTrackingId(), establishmentId);
        return saved;
    }

    public String nomEtablissement(UUID establishmentId) {
        return etablissements.findByTrackingId(establishmentId)
                .map(etablissement -> etablissement.getTitre())
                .orElse(null);
    }

    public void inscrire(UUID eleveId, String annee, UUID establishmentId) {
        verifierEtablissement(establishmentId);
        if (eleves.findByTrackingId(eleveId).isEmpty()) {
            throw new IllegalArgumentException("Élève introuvable.");
        }
        jdbc.update("""
                insert into school_enrollments (student_id, academic_year, establishment_id) values (?, ?, ?)
                on conflict (student_id, academic_year) do update set establishment_id = excluded.establishment_id
                """, eleveId, annee, establishmentId);
    }

    public void verifierEnvoi(UUID accountId, UUID establishmentId, UUID studentId, String year) {
        Integer count = jdbc.queryForObject("""
                select count(*) from school_partners p join school_enrollments i
                  on p.establishment_id = i.establishment_id
                where p.account_id = ? and p.establishment_id = ?
                  and i.student_id = ? and i.academic_year = ?
                """, Integer.class, accountId, establishmentId, studentId, year);
        if (count == null || count == 0) {
            throw new AccessDeniedException("Élève hors du périmètre de cet établissement.");
        }
    }

    public UUID verifierEnvoi(UUID accountId, UUID studentId, String year) {
        UUID establishmentId = etablissement(accountId);
        if (!estPartenaire(accountId) || establishmentId == null) {
            throw new AccessDeniedException("Ce compte n’est pas un partenaire scolaire actif.");
        }
        verifierEnvoi(accountId, establishmentId, studentId, year);
        return establishmentId;
    }

    public java.util.List<EleveInscrit> listerEleves(UUID accountId, String year) {
        if (!estPartenaire(accountId)) {
            throw new AccessDeniedException("Ce compte n’est pas un partenaire scolaire actif.");
        }
        if (year == null || !year.matches("[0-9]{4}-[0-9]{4}")) {
            throw new IllegalArgumentException("Année attendue au format AAAA-AAAA.");
        }
        UUID establishmentId = etablissement(accountId);
        return jdbc.query("""
                select u.tracking_id, u.prenom, u.nom, e.niveau
                from school_enrollments i
                join utilisateurs u on u.tracking_id = i.student_id
                join eleves e on e.id = u.id
                where i.establishment_id = ? and i.academic_year = ? and u.est_actif = true
                order by u.nom, u.prenom, u.tracking_id
                """, (rs, rowNum) -> new EleveInscrit(
                rs.getObject("tracking_id", UUID.class),
                rs.getString("prenom"),
                rs.getString("nom"),
                rs.getString("niveau")), establishmentId, year);
    }

    public record EleveInscrit(UUID trackingId, String prenom, String nom, String niveau) {}

    private void verifierEtablissement(UUID id) {
        if (etablissements.findByTrackingId(id).isEmpty()) {
            throw new IllegalArgumentException("Établissement introuvable.");
        }
    }
}
