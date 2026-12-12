package tg.edtch.activEducation.profil.application.controller;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import tg.edtch.activEducation.shared.security.userdetails.CustomUserDetails;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import tg.edtch.activEducation.profil.domain.service.SuiviLyceeService;

import java.time.LocalDate;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/eleves/{trackingId}/suivi")
@RequiredArgsConstructor
public class SuiviLyceeController {
    private final SuiviLyceeService service;

    @GetMapping
    @PreAuthorize("@security.isOwner(#trackingId) or @security.isOwnChild(#trackingId) or hasRole('ADMIN') or (hasRole('CONSEILLER') and @suiviLyceeService.estConseillerAutorise(#trackingId, principal.trackingId))")
    public SuiviLyceeService.Suivi consulter(@PathVariable UUID trackingId) {
        return service.consulter(trackingId);
    }

    @GetMapping("/partage")
    @PreAuthorize("hasRole('ELEVE') and @security.isOwner(#trackingId)")
    public SuiviLyceeService.Partage consulterPartage(@PathVariable UUID trackingId) {
        return service.consulterPartage(trackingId);
    }

    @PutMapping("/partage")
    @PreAuthorize("hasRole('ELEVE') and @security.isOwner(#trackingId)")
    public ResponseEntity<Void> partager(@PathVariable UUID trackingId, @RequestBody PartageRequest request) {
        service.partager(trackingId, request.conseillerId());
        return ResponseEntity.noContent().build();
    }

    @PutMapping("/actions/{action}")
    @PreAuthorize("hasRole('ELEVE') and @security.isOwner(#trackingId)")
    public ResponseEntity<Void> cocher(@PathVariable UUID trackingId, @PathVariable String action,
                                       @Valid @RequestBody ActionRequest request) {
        service.cocher(trackingId, request.jour(), action, request.terminee());
        return ResponseEntity.noContent().build();
    }

    @PutMapping("/conseil")
    @PreAuthorize("hasRole('CONSEILLER') and @suiviLyceeService.estConseillerAutorise(#trackingId, principal.trackingId)")
    public ResponseEntity<Void> proposerConseil(@PathVariable UUID trackingId,
                                               @AuthenticationPrincipal CustomUserDetails conseiller,
                                               @Valid @RequestBody ConseilRequest request) {
        service.proposerConseil(trackingId, conseiller.getTrackingId(), request.conseil());
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/bac/releves/{documentId}")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<byte[]> lireReleve(@PathVariable UUID trackingId, @PathVariable UUID documentId) {
        return ResponseEntity.ok()
                .contentType(MediaType.APPLICATION_OCTET_STREAM)
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment")
                .body(service.lireReleve(trackingId, documentId));
    }

    @PostMapping("/bac")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Void> confirmerBac(@PathVariable UUID trackingId, @Valid @RequestBody BacRequest request) {
        service.confirmerBac(trackingId, request.documentId());
        return ResponseEntity.noContent().build();
    }

    @ExceptionHandler(ResponseStatusException.class)
    ResponseEntity<Void> handleStatus(ResponseStatusException exception) {
        return ResponseEntity.status(exception.getStatusCode()).build();
    }

    public record ActionRequest(@NotNull LocalDate jour, @NotNull Boolean terminee) {}
    public record PartageRequest(UUID conseillerId) {}
    public record ConseilRequest(@NotBlank @Size(max = 500) String conseil) {}
    public record BacRequest(@NotNull UUID documentId) {}
}
