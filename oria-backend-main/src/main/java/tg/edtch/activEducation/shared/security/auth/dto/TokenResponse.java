package tg.edtch.activEducation.shared.security.auth.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;
import java.util.UUID;

@Data
@Builder
@AllArgsConstructor
@NoArgsConstructor
public class TokenResponse {
    private String accessToken;
    private String refreshToken;
    private UUID trackingId;
    private String typeUtilisateur;
    private String nom;
    private String prenom;
    private String email;
    private List<String> roles;
    private long expiresInMs;
    private boolean requires2fa;
    private String challengeToken;
}
