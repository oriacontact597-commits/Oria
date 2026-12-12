package tg.edtch.activEducation.shared.ai.service;

import org.junit.jupiter.api.Test;
import org.springframework.web.server.ResponseStatusException;
import tg.edtch.activEducation.bibliotheque.domain.entite.FicheFiliere;
import tg.edtch.activEducation.profil.repository.EleveRepository;
import tg.edtch.activEducation.shared.ai.domain.dto.OriaRequest;
import tg.edtch.activEducation.shared.ai.domain.entite.OriaMessage;
import tg.edtch.activEducation.shared.ai.repository.OriaMessageRepository;
import tg.edtch.activEducation.shared.llm.LlmGateway;

import java.time.Instant;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

class OriaServiceTest {
    private final OriaMessageRepository messages = mock(OriaMessageRepository.class);
    private final OriaRechercheContexteService catalogue = mock(OriaRechercheContexteService.class);
    private final OriaService service = new OriaService(
            mock(LlmGateway.class), messages, catalogue, mock(EleveRepository.class));

    @Test
    void returnsCatalogueSuggestionsAndPersistsBothMessagesWithoutProvider() {
        var request = new OriaRequest();
        request.setMessage("Quelles études en informatique ?");
        when(catalogue.rechercher(request.getMessage())).thenReturn(List.of(
                FicheFiliere.builder().titre("Licence informatique").build()));

        var response = service.sendMessageAndPersist(request, "eleve@example.org");

        assertTrue(response.getMessage().contains("Licence informatique"));
        assertEquals(List.of("user", "assistant"), response.getHistorique().stream()
                .map(message -> message.getRole()).toList());
        verify(messages, times(2)).save(any(OriaMessage.class));
    }

    @Test
    void rejectsAnotherUsersSessionBeforeReadingTheDatabase() {
        assertThrows(ResponseStatusException.class,
                () -> service.getSessionHistory("conv-autre@example.org", "eleve@example.org"));
        verifyNoInteractions(messages);
    }

    @Test
    void restoresOnlyTheCurrentUsersHistoryInChronologicalOrder() {
        String user = "eleve@example.org";
        String session = "conv-" + user;
        Instant earlier = Instant.parse("2026-11-19T00:00:00Z");
        when(messages.findTop50BySessionIdAndUserIdOrderByMessageTimestampDescIdDesc(session, user))
                .thenReturn(List.of(
                        OriaMessage.builder().role("assistant").contenu("Une piste").messageTimestamp(earlier.plusSeconds(1)).build(),
                        OriaMessage.builder().role("user").contenu("Ma question").messageTimestamp(earlier).build()));

        var history = service.getSessionHistory(null, user);

        assertEquals(session, history.getSessionId());
        assertEquals("Ma question", history.getHistorique().getFirst().getContenu());
        assertEquals("Une piste", history.getHistorique().getLast().getContenu());
    }
}
