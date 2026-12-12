package tg.edtch.activEducation.diagnostic.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.stereotype.Repository;
import org.springframework.data.repository.query.Param;
import tg.edtch.activEducation.diagnostic.domain.entite.SeuilAdmission;

import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface SeuilAdmissionRepository extends JpaRepository<SeuilAdmission, Long> {

    @Query("""
            select s.filiere.id as filiereId, max(s.noteMinimum) as minimum
            from SeuilAdmission s
            where s.filiere.id in :filiereIds and s.noteMinimum > 0 and s.noteMinimum <= 20
                and lower(trim(s.matiereRequise)) in ('moyenne générale', 'moyenne generale')
            group by s.filiere.id
            """)
    List<SeuilGeneral> trouverSeuilsGeneraux(@Param("filiereIds") Collection<Long> filiereIds);

    interface SeuilGeneral {
        Long getFiliereId();
        Double getMinimum();
    }

    /** Recherche par identifiant public du seuil. */
    Optional<SeuilAdmission> findByTrackingId(UUID trackingId);

    /**
     * Tous les seuils d'admission d'une filière (via son trackingId public hérité
     * de Fiche).
     */
    List<SeuilAdmission> findByFiliereTrackingId(UUID filiereTrackingId);
}
