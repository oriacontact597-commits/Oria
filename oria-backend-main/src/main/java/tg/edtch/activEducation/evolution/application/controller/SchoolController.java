package tg.edtch.activEducation.evolution.application.controller;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.Size;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import tg.edtch.activEducation.shared.security.userdetails.CustomUserDetails;
import tg.edtch.activEducation.evolution.application.service.SchoolPartnershipService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import tg.edtch.activEducation.evolution.application.dto.BulletinSubmissionRequest;
import tg.edtch.activEducation.evolution.application.dto.BulletinSubmissionResponse;
import tg.edtch.activEducation.evolution.domain.entite.BulletinHistory;
import tg.edtch.activEducation.evolution.domain.repository.BulletinHistoryRepository;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

/**
 * Gestion des bulletins officiels par l'administration.
 *
 * <p>POST /api/v1/school/bulletins</p>
 *
 * <p>Ce endpoint alimente le Student Evolution Engine : les notes insérées
 * déclenchent un recalcul automatique du SEP à la prochaine requête
 * /evolution/{studentId}/compute.</p>
 */
@RestController
@RequestMapping("/api/v1/school")
@RequiredArgsConstructor
@Slf4j
public class SchoolController {

    private final BulletinHistoryRepository bulletinRepository;
    private final SchoolPartnershipService schoolPartnershipService;

    @GetMapping("/partenariat")
    @PreAuthorize("hasRole('ADMIN') or (hasRole('ECOLE') and @schoolPartnershipService.estPartenaire(principal.trackingId))")
    public Partenariat partenariat(@AuthenticationPrincipal CustomUserDetails user) {
        UUID establishmentId = schoolPartnershipService.etablissement(user.getTrackingId());
        return new Partenariat(establishmentId,
                establishmentId == null ? null : schoolPartnershipService.nomEtablissement(establishmentId));
    }

    @PostMapping("/comptes")
    @PreAuthorize("hasAnyRole('ADMIN', 'SUPER_ADMIN')")
    public ResponseEntity<CompteEcoleCree> creerCompteEcole(@Valid @RequestBody CreerCompteEcoleRequest request) {
        var compte = schoolPartnershipService.creerCompteEcole(request.email(), request.prenom(), request.nom(),
                request.motDePasse(), request.establishmentId());
        return ResponseEntity.status(201).body(new CompteEcoleCree(compte.getTrackingId(), compte.getEmail(),
                request.establishmentId()));
    }

    @GetMapping("/eleves")
    @PreAuthorize("hasRole('ECOLE') and @schoolPartnershipService.estPartenaire(principal.trackingId)")
    public List<SchoolPartnershipService.EleveInscrit> listerEleves(
            @AuthenticationPrincipal CustomUserDetails user,
            @RequestParam String academicYear) {
        return schoolPartnershipService.listerEleves(user.getTrackingId(), academicYear);
    }

    @PutMapping("/partenariats/{accountId}")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Void> autoriser(@PathVariable UUID accountId, @Valid @RequestBody EtablissementRequest request) {
        schoolPartnershipService.autoriser(accountId, request.establishmentId());
        return ResponseEntity.noContent().build();
    }

    @DeleteMapping("/partenariats/{accountId}")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Void> retirer(@PathVariable UUID accountId) {
        schoolPartnershipService.retirer(accountId);
        return ResponseEntity.noContent().build();
    }

    @PutMapping("/inscriptions/{studentId}/{year}")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Void> inscrire(@PathVariable UUID studentId, @PathVariable String year,
                                          @Valid @RequestBody EtablissementRequest request) {
        if (!year.matches("[0-9]{4}-[0-9]{4}")) {
            throw new IllegalArgumentException("Année attendue au format AAAA-AAAA.");
        }
        schoolPartnershipService.inscrire(studentId, year, request.establishmentId());
        return ResponseEntity.noContent().build();
    }

    public record Partenariat(UUID establishmentId, String establishmentName) {}
    public record CreerCompteEcoleRequest(@NotBlank @Email @Size(max = 150) String email,
                                          @NotBlank @Size(max = 100) String nom,
                                          @NotBlank @Size(max = 100) String prenom,
                                          @NotBlank @Size(min = 12, max = 100) String motDePasse,
                                          @NotNull UUID establishmentId) {}
    public record CompteEcoleCree(UUID trackingId, String email, UUID establishmentId) {}
    public record EtablissementRequest(@NotNull UUID establishmentId) {}

    @PostMapping("/bulletins")
    @PreAuthorize("hasRole('ADMIN') or (hasRole('ECOLE') and @schoolPartnershipService.estPartenaire(principal.trackingId))")
    @Transactional
    public ResponseEntity<BulletinSubmissionResponse> submitBulletin(
            @Valid @RequestBody BulletinSubmissionRequest request,
            @AuthenticationPrincipal CustomUserDetails user) {
        boolean admin = user.getAuthorities().stream().anyMatch(role -> role.getAuthority().equals("ROLE_ADMIN"));
        UUID establishmentId = request.getEstablishmentId();
        if (admin && establishmentId == null) {
            throw new IllegalArgumentException("L’établissement est obligatoire pour un envoi administrateur.");
        }
        if (!admin) {
            establishmentId = schoolPartnershipService.verifierEnvoi(user.getTrackingId(),
                    request.getStudentId(), request.getAcademicYear());
        }
        var matieres = new java.util.HashSet<String>();
        for (var note : request.getGrades()) {
            if (!matieres.add(note.getSubject().strip().toLowerCase(java.util.Locale.ROOT))) {
                throw new IllegalArgumentException("Une matière ne peut apparaître qu’une fois dans l’envoi.");
            }
        }

        log.info("SchoolController.submitBulletin student={} year={} T{} grades={}",
                request.getStudentId(), request.getAcademicYear(),
                request.getTrimester(), request.getGrades().size());

        UUID submissionId = UUID.randomUUID();
        List<UUID> insertedTrackingIds = new ArrayList<>();

        for (BulletinSubmissionRequest.SubjectGrade sg : request.getGrades()) {
            BulletinHistory bulletin = BulletinHistory.builder()
                    .studentId(request.getStudentId())
                    .academicYear(request.getAcademicYear())
                    .trimester(request.getTrimester())
                    .subject(sg.getSubject().strip())
                    .grade(sg.getGrade())
                    .classAverage(sg.getClassAverage())
                    .rankInClass(sg.getRankInClass())
                    .appreciation(sg.getAppreciation())
                    .isOfficial(true)
                    .sentByEstablishmentId(establishmentId)
                    .receivedAt(java.time.LocalDateTime.now())
                    .build();
            BulletinHistory saved = bulletinRepository.save(bulletin);
            insertedTrackingIds.add(saved.getTrackingId());
        }

        BulletinSubmissionResponse response = BulletinSubmissionResponse.builder()
                .submissionId(submissionId)
                .studentId(request.getStudentId())
                .academicYear(request.getAcademicYear())
                .trimester(request.getTrimester())
                .gradesInserted(insertedTrackingIds.size())
                .bulletinTrackingIds(insertedTrackingIds)
                .message("Bulletin enregistré. Le profil élève sera recalculé à la prochaine consultation.")
                .build();

        log.info("SchoolController OK submission={} bulletins={}",
                submissionId, insertedTrackingIds.size());
        return ResponseEntity.ok(response);
    }

    @GetMapping("/bulletins/{studentId}")
    @PreAuthorize("hasRole('ADMIN') or @security.isOwner(#studentId) or @security.isOwnChild(#studentId)")
    public ResponseEntity<List<NoteOfficielle>> getBulletins(@PathVariable UUID studentId) {
        var notes = new java.util.LinkedHashMap<List<Object>, NoteOfficielle>();
        for (BulletinHistory note : bulletinRepository.findOfficialHistory(studentId)) {
            var cle = List.<Object>of(note.getAcademicYear(), note.getTrimester(),
                    note.getSubject().strip().toLowerCase(java.util.Locale.ROOT));
            notes.putIfAbsent(cle, new NoteOfficielle(note.getAcademicYear(), note.getTrimester(),
                    note.getSubject(), note.getGrade(), note.getSentByEstablishmentId()));
        }
        return ResponseEntity.ok(List.copyOf(notes.values()));
    }

    public record NoteOfficielle(String academicYear, int trimester, String subject,
                                 java.math.BigDecimal grade, UUID establishmentId) {}
}
