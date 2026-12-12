package tg.edtch.activEducation.profil.domain.service;

import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import tg.edtch.activEducation.profil.domain.entite.Document;
import tg.edtch.activEducation.profil.domain.entite.Eleve;
import tg.edtch.activEducation.profil.domain.enums.NiveauScolaire;
import tg.edtch.activEducation.profil.domain.enums.TypeApprenant;
import tg.edtch.activEducation.profil.domain.repository.NotesHistoriqueRepository;
import tg.edtch.activEducation.profil.repository.DocumentRepository;
import tg.edtch.activEducation.profil.repository.EleveRepository;
import tg.edtch.activEducation.shared.minio.service.MinioService;

import java.time.LocalDate;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class SuiviLyceeServiceTest {
    private final EleveRepository eleves = mock(EleveRepository.class);
    private final DocumentRepository documents = mock(DocumentRepository.class);
    private final JdbcTemplate jdbc = mock(JdbcTemplate.class);
    private final SuiviLyceeService suivi = new SuiviLyceeService(eleves, documents,
            mock(NotesHistoriqueRepository.class), jdbc, mock(MinioService.class),
            mock(tg.edtch.activEducation.accompagnement.repository.RendezVousRepository.class));

    @Test
    void uploadedDocumentGetsAPublicIdFromItsBuilder() {
        assertNotNull(Document.builder().build().getTrackingId());
    }

    @Test
    void confirmsBacWithoutChangingLastSchoolLevel() {
        Eleve eleve = eleve();
        UUID documentId = UUID.randomUUID();
        when(documents.findByTrackingId(documentId)).thenReturn(Optional.of(Document.builder()
                .trackingId(documentId).typeDocument(Document.TypeDocument.RELEVE_NOTES).eleve(eleve).build()));

        suivi.confirmerBac(eleve.getTrackingId(), documentId);

        assertEquals(TypeApprenant.BACHELIER, eleve.getTypeApprenant());
        assertEquals(NiveauScolaire.LYCEE_TLE, eleve.getNiveau());
        assertEquals(documentId, eleve.getBacDocumentTrackingId());
        assertNotNull(eleve.getBacConfirmeLe());
    }

    @Test
    void anotherStudentsDocumentCannotUnlockRecommendations() {
        Eleve eleve = eleve();
        UUID documentId = UUID.randomUUID();
        when(documents.findByTrackingId(documentId)).thenReturn(Optional.of(Document.builder()
                .trackingId(documentId).typeDocument(Document.TypeDocument.RELEVE_NOTES)
                .eleve(Eleve.builder().id(42L).build()).build()));

        assertThrows(IllegalArgumentException.class, () -> suivi.confirmerBac(eleve.getTrackingId(), documentId));
        assertNull(eleve.getBacConfirmeLe());
    }

    @Test
    void actionsCannotBeBackdated() {
        assertThrows(IllegalArgumentException.class,
                () -> suivi.cocher(UUID.randomUUID(), LocalDate.of(2000, 1, 1), "REVISION", true));
        verifyNoInteractions(eleves, jdbc);
    }

    private Eleve eleve() {
        Eleve eleve = Eleve.builder()
                .id(3L).trackingId(UUID.randomUUID()).typeApprenant(TypeApprenant.LYCEEN)
                .niveau(NiveauScolaire.LYCEE_TLE).build();
        when(eleves.findByTrackingId(eleve.getTrackingId())).thenReturn(Optional.of(eleve));
        return eleve;
    }
}
