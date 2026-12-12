package tg.edtch.activEducation.profil.domain.entite;

import jakarta.persistence.*;
import lombok.*;
import lombok.experimental.SuperBuilder;
import tg.edtch.activEducation.profil.domain.converter.NiveauScolaireConverter;
import tg.edtch.activEducation.profil.domain.enums.NiveauScolaire;
import tg.edtch.activEducation.profil.domain.enums.TypeApprenant;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

/**
 * Entité représentant un élève / étudiant.
 * Table jointe : eleves (id référence utilisateurs.id)
 */
@Entity
@Table(name = "eleves")
@PrimaryKeyJoinColumn(name = "id")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@SuperBuilder
public class Eleve extends Utilisateur {

    /**
     * Niveau scolaire courant.
     *
     * <p>Stocké en VARCHAR(20) en base (rétrocompatibilité avec les anciens
     * libellés libres saisis avant la migration) mais mappé côté Java via
     * l'enum {@link NiveauScolaire} grâce au converter
     * {@link NiveauScolaireConverter}.</p>
     *
     * <p>Le parsing tolérant {@link NiveauScolaire#parse(String)} permet
     * d'absorber les anciennes valeurs ("Terminale C", "Licence 2", etc.).</p>
     *
     * <p>Voir {@code CHANGELOG_SCHEMA.md} § 1.</p>
     */
    @Convert(converter = NiveauScolaireConverter.class)
    @Column(name = "niveau", length = 20)
    private NiveauScolaire niveau;

    /**
     * Type d'apprenant (Ecolier, Collégien, Lycéen, etc.)
     */
    @Enumerated(EnumType.STRING)
    @Column(name = "type_apprenant", length = 50)
    private TypeApprenant typeApprenant;

    /**
     * Nom de l'établissement de l'élève.
     */
    @Column(name = "etablissement", length = 200)
    private String etablissement;

    /**
     * Filière ou Série actuelle (ex: "Série D", "Génie Logiciel").
     */
    @Column(name = "filiere", length = 150)
    private String filiere;

    /**
     * Relation avec les documents (bulletins) de l'élève.
     */
    @OneToMany(mappedBy = "eleve", cascade = CascadeType.ALL, orphanRemoval = true, fetch = FetchType.LAZY)
    @Builder.Default
    private List<Document> documents = new ArrayList<>();

    /**
     * Parent(s) rattaché(s) à cet élève.
     */
    @ManyToMany(mappedBy = "enfants", fetch = FetchType.LAZY)
    @Builder.Default
    private List<Parent> parents = new ArrayList<>();

    /**
     * Matières préférées de l'élève (stockées en CSV dans une colonne TEXT).
     */
    @Column(name = "matieres_preferees", columnDefinition = "TEXT")
    private String matieresPreferees;

    /**
     * Style d'apprentissage préféré (ex: "Visuel", "Auditif", "Kinesthésique").
     */
    @Column(name = "style_apprentissage", length = 100)
    private String styleApprentissage;

    /**
     * Métier souhaité par l'élève (ex: "Médecin", "Ingénieur", "Avocat").
     */
    @Column(name = "metier_souhaite", length = 200)
    private String metierSouhaite;

    /**
     * Date de naissance de l'élève. Sert au calcul de l'âge pour le consentement
     * parental (cf. {@link tg.edtch.activEducation.profil.domain.service.ConsentementParentalService}).
     * Nullable : pas de migration de données, les élèves existants n'ont pas de date.
     */
    @Column(name = "bac_confirme_le")
    private java.time.Instant bacConfirmeLe;

    @Column(name = "bac_document_tracking_id")
    private java.util.UUID bacDocumentTrackingId;

    @Column(name = "suivi_conseiller_tracking_id")
    private java.util.UUID suiviConseillerTrackingId;

    @Column(name = "date_naissance")
    private LocalDate dateNaissance;
}
