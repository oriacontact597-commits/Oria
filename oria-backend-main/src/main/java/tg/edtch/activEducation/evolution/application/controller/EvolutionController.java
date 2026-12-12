package tg.edtch.activEducation.evolution.application.controller;

import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.http.HttpStatus;
import tg.edtch.activEducation.profil.domain.service.SuiviLyceeService;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import tg.edtch.activEducation.evolution.application.service.RecommendationOrchestrator;
import tg.edtch.activEducation.evolution.application.service.ScoringConfigService;
import tg.edtch.activEducation.evolution.application.service.StudentEvolutionService;
import tg.edtch.activEducation.evolution.domain.entite.StudentEvolutionProfile;
import tg.edtch.activEducation.evolution.engines.Engine;
import tg.edtch.activEducation.evolution.engines.EventEngine;

import java.util.Map;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/evolution")
@RequiredArgsConstructor
public class EvolutionController {

    private static final String ACCES_PROFIL = "hasAnyRole('ADMIN', 'SUPER_ADMIN')"
            + " or (hasRole('ELEVE') and @security.isOwner(#studentId))"
            + " or (hasRole('PARENT') and @security.isOwnChild(#studentId))"
            + " or (hasRole('CONSEILLER') and @suiviLyceeService.estConseillerAutorise(#studentId, principal.trackingId))";

    private final StudentEvolutionService service;
    private final RecommendationOrchestrator orchestrator;
    private final ScoringConfigService scoringConfigService;
    private final EventEngine eventEngine;
    private final SuiviLyceeService suiviLycee;

    @PostMapping("/{studentId}/compute")
    @PreAuthorize(ACCES_PROFIL)
    public ResponseEntity<StudentEvolutionProfile> compute(@PathVariable UUID studentId) {
        return ResponseEntity.ok(service.compute(studentId));
    }

    @GetMapping("/{studentId}")
    @PreAuthorize(ACCES_PROFIL)
    public ResponseEntity<StudentEvolutionProfile> get(@PathVariable UUID studentId) {
        return ResponseEntity.ok(service.get(studentId));
    }

    @PostMapping("/{studentId}/orchestrate")
    @PreAuthorize(ACCES_PROFIL)
    public ResponseEntity<RecommendationOrchestrator.OrchestratedResult> orchestrate(
            @PathVariable UUID studentId,
            @RequestParam(required = false) String country,
            @RequestParam(required = false) String config) {
        if (!suiviLycee.bacConfirme(studentId)) {
            return ResponseEntity.status(HttpStatus.CONFLICT).build();
        }
        return ResponseEntity.ok(orchestrator.orchestrate(studentId, country, config));
    }

    @GetMapping("/configs")
    @PreAuthorize("hasAnyRole('ADMIN', 'SUPER_ADMIN')")
    public ResponseEntity<Map<String, Double>> getDefaultConfig() {
        return ResponseEntity.ok(scoringConfigService.getDefaultWeights());
    }

    @GetMapping("/{studentId}/events")
    @PreAuthorize(ACCES_PROFIL)
    public ResponseEntity<Engine.Output> getEvents(@PathVariable UUID studentId) {
        return ResponseEntity.ok(eventEngine.evaluate(studentId));
    }

    @GetMapping("/_health")
    public ResponseEntity<Map<String, String>> health() {
        return ResponseEntity.ok(Map.of(
                "status", "ok",
                "module", "evolution",
                "phase", "3"));
    }
}
