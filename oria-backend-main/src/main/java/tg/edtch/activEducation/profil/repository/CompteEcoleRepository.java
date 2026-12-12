package tg.edtch.activEducation.profil.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import tg.edtch.activEducation.profil.domain.entite.CompteEcole;

import java.util.Optional;
import java.util.UUID;

public interface CompteEcoleRepository extends JpaRepository<CompteEcole, Long> {
    Optional<CompteEcole> findByTrackingId(UUID trackingId);
}
