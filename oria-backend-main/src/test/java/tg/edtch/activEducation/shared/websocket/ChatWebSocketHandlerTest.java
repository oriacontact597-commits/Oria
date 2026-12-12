package tg.edtch.activEducation.shared.websocket;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.web.socket.CloseStatus;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;
import tg.edtch.activEducation.accompagnement.domain.entite.Message;
import tg.edtch.activEducation.accompagnement.repository.MessageRepository;
import tg.edtch.activEducation.profil.domain.entite.Eleve;
import tg.edtch.activEducation.shared.security.jwt.JwtService;
import tg.edtch.activEducation.shared.security.userdetails.CustomUserDetails;
import tg.edtch.activEducation.shared.security.userdetails.UtilisateurDetailsService;

import java.net.URI;
import java.time.LocalDateTime;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class ChatWebSocketHandlerTest {
    private final JwtService jwt = mock(JwtService.class);
    private final UtilisateurDetailsService users = mock(UtilisateurDetailsService.class);
    private final StringRedisTemplate redis = mock(StringRedisTemplate.class);
    private final MessageRepository messages = mock(MessageRepository.class);
    private final ObjectMapper mapper = new ObjectMapper();
    private final ChatWebSocketHandler handler = new ChatWebSocketHandler(jwt, users, redis, messages, mapper);

    @Test
    void relaysOnlyTheStoredMessageForTheAuthenticatedSender() throws Exception {
        UUID senderId = UUID.randomUUID();
        UUID recipientId = UUID.randomUUID();
        UUID messageId = UUID.randomUUID();
        WebSocketSession sender = connect("sender", senderId);
        WebSocketSession recipient = connect("recipient", recipientId);
        Eleve student = mock(Eleve.class);
        when(student.getTrackingId()).thenReturn(recipientId);
        Message saved = Message.builder()
                .trackingId(messageId)
                .destinataire(student)
                .contenu("Texte enregistré")
                .dateEnvoi(LocalDateTime.of(2026, 11, 18, 12, 0))
                .build();

        TextMessage request = new TextMessage("""
                {"messageId":"%s","contenu":"Texte fourni par le client"}
                """.formatted(messageId));
        handler.handleTextMessage(sender, request);
        verify(recipient, never()).sendMessage(any());

        when(messages.findByTrackingIdAndExpediteurTrackingId(messageId, senderId)).thenReturn(Optional.of(saved));
        handler.handleTextMessage(sender, request);

        var capture = ArgumentCaptor.forClass(TextMessage.class);
        verify(recipient).sendMessage(capture.capture());
        var payload = mapper.readTree(capture.getValue().getPayload());
        assertEquals("Texte enregistré", payload.path("contenu").asText());
        assertEquals(senderId.toString(), payload.path("expediteurTrackingId").asText());
        assertEquals(recipientId.toString(), payload.path("destinataireTrackingId").asText());
    }

    @Test
    void closesTheConnectionWhenItsTokenHasBeenRevoked() throws Exception {
        WebSocketSession sender = connect("sender", UUID.randomUUID());
        when(redis.hasKey("blacklist:sender")).thenReturn(true);

        handler.handleTextMessage(sender, new TextMessage("{}"));

        verify(sender).close(CloseStatus.POLICY_VIOLATION);
    }

    private WebSocketSession connect(String token, UUID userId) {
        CustomUserDetails user = mock(CustomUserDetails.class);
        WebSocketSession session = mock(WebSocketSession.class);
        when(session.getUri()).thenReturn(URI.create("ws://localhost/ws/chat?token=" + token));
        when(session.isOpen()).thenReturn(true);
        when(users.loadUserByUsername(token)).thenReturn(user);
        when(user.isEnabled()).thenReturn(true);
        when(user.getTrackingId()).thenReturn(userId);
        when(jwt.extractUsername(token)).thenReturn(token);
        when(jwt.extractJti(token)).thenReturn(token);
        when(jwt.isTokenValid(token, user)).thenReturn(true);
        handler.afterConnectionEstablished(session);
        return session;
    }
}
