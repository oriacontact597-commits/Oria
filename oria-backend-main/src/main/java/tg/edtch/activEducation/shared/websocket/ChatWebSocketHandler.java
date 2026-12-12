package tg.edtch.activEducation.shared.websocket;

import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.CloseStatus;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;
import org.springframework.web.socket.handler.TextWebSocketHandler;
import tg.edtch.activEducation.accompagnement.domain.entite.Message;
import tg.edtch.activEducation.accompagnement.repository.MessageRepository;
import tg.edtch.activEducation.shared.security.userdetails.CustomUserDetails;
import tg.edtch.activEducation.shared.security.userdetails.UtilisateurDetailsService;
import tg.edtch.activEducation.shared.security.jwt.JwtService;

import java.io.IOException;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;

@Slf4j
@Component
@RequiredArgsConstructor
public class ChatWebSocketHandler extends TextWebSocketHandler {

    private final JwtService jwtService;
    private final UtilisateurDetailsService userDetailsService;
    private final StringRedisTemplate redisTemplate;
    private final MessageRepository messageRepository;
    private final ObjectMapper objectMapper;

    private final Map<UUID, WebSocketSession> sessions = new ConcurrentHashMap<>();

    @Override
    public void afterConnectionEstablished(WebSocketSession session) {
        UUID userId = authenticatedUserId(session);
        if (userId == null) {
            closeUnauthorized(session);
            return;
        }
        sessions.put(userId, session);
        log.info("WebSocket connecté: {}", userId);
    }

    @Override
    protected void handleTextMessage(WebSocketSession session, TextMessage message) throws IOException {
        UUID senderId = authenticatedUserId(session);
        if (senderId == null) {
            closeUnauthorized(session);
            return;
        }

        UUID messageId;
        try {
            String id = objectMapper.readTree(message.getPayload()).path("messageId").asText();
            messageId = UUID.fromString(id);
        } catch (IOException | IllegalArgumentException e) {
            return;
        }

        Message saved = messageRepository.findByTrackingIdAndExpediteurTrackingId(messageId, senderId)
                .orElse(null);
        if (saved == null) {
            return;
        }

        UUID recipientId = saved.getDestinataire().getTrackingId();
        WebSocketSession recipient = sessions.get(recipientId);
        if (recipient == null || !recipient.isOpen()) {
            return;
        }
        if (!recipientId.equals(authenticatedUserId(recipient))) {
            closeUnauthorized(recipient);
            return;
        }

        send(recipient, Map.of(
                "messageId", saved.getTrackingId(),
                "expediteurTrackingId", senderId,
                "destinataireTrackingId", recipientId,
                "contenu", saved.getContenu(),
                "dateEnvoi", saved.getDateEnvoi().toString(),
                "lu", Boolean.TRUE.equals(saved.getLu())));
        send(session, Map.of("type", "delivered", "messageId", messageId));
    }

    private UUID authenticatedUserId(WebSocketSession session) {
        String token = extractToken(session);
        if (token == null) {
            return null;
        }
        try {
            String email = jwtService.extractUsername(token);
            var user = userDetailsService.loadUserByUsername(email);
            if (user instanceof CustomUserDetails details && details.isEnabled()
                    && jwtService.isTokenValid(token, details)
                    && !Boolean.TRUE.equals(redisTemplate.hasKey("blacklist:" + jwtService.extractJti(token)))) {
                return details.getTrackingId();
            }
        } catch (RuntimeException e) {
            log.debug("Authentification WebSocket refusée");
        }
        return null;
    }

    private void send(WebSocketSession session, Map<String, ?> payload) throws IOException {
        TextMessage message = new TextMessage(objectMapper.writeValueAsString(payload));
        synchronized (session) {
            if (session.isOpen()) {
                session.sendMessage(message);
            }
        }
    }

    @Override
    public void afterConnectionClosed(WebSocketSession session, CloseStatus status) {
        sessions.values().remove(session);
        log.info("WebSocket déconnecté: {}", status);
    }

    private String extractToken(WebSocketSession session) {
        String query = session.getUri() != null ? session.getUri().getQuery() : null;
        if (query != null) {
            for (String param : query.split("&")) {
                String[] parts = param.split("=", 2);
                if (parts.length == 2 && "token".equals(parts[0])) {
                    return parts[1];
                }
            }
        }
        return null;
    }

    private void closeUnauthorized(WebSocketSession session) {
        try {
            session.close(CloseStatus.POLICY_VIOLATION);
        } catch (IOException ignored) {}
    }

    public record ChatMessage(
            String messageId,
            String expediteurTrackingId,
            String destinataireTrackingId,
            String contenu,
            long timestamp
    ) {}
}
