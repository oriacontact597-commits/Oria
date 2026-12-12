package tg.edtch.activEducation.evolution.application.service;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.authentication.TestingAuthenticationToken;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.test.context.junit.jupiter.SpringJUnitConfig;
import tg.edtch.activEducation.accompagnement.repository.RendezVousRepository;
import tg.edtch.activEducation.evolution.application.controller.EvolutionController;
import tg.edtch.activEducation.evolution.application.controller.SchoolController;
import tg.edtch.activEducation.evolution.domain.repository.BulletinHistoryRepository;
import tg.edtch.activEducation.evolution.engines.EventEngine;
import tg.edtch.activEducation.profil.repository.ParentRepository;
import tg.edtch.activEducation.shared.security.expression.CustomSecurityExpressionRoot;
import tg.edtch.activEducation.shared.security.userdetails.CustomUserDetails;

import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

@SpringJUnitConfig(EvolutionAuthorizationTest.Config.class)
class EvolutionAuthorizationTest {
    @Autowired
    EvolutionController evolution;

    @Autowired
    SchoolController school;

    @Autowired
    SchoolPartnershipService partnerships;

    @AfterEach
    void clearAuthentication() {
        SecurityContextHolder.clearContext();
    }

    @Test
    void studentCanAccessOwnProfileOnly() {
        UUID studentId = UUID.randomUUID();
        authenticate(studentId, "Eleve", "ROLE_ELEVE");

        assertDoesNotThrow(() -> evolution.get(studentId));
        UUID otherStudent = UUID.randomUUID();
        assertThrows(AccessDeniedException.class, () -> evolution.get(otherStudent));
        assertThrows(AccessDeniedException.class, () -> evolution.compute(otherStudent));
        assertThrows(AccessDeniedException.class, () -> evolution.orchestrate(otherStudent, null, null));
        assertThrows(AccessDeniedException.class, () -> evolution.getEvents(otherStudent));
    }

    @Test
    void unlinkedParentAndCounselorCannotReadProfile() {
        UUID studentId = UUID.randomUUID();
        authenticate(UUID.randomUUID(), "Parent", "ROLE_PARENT");
        assertThrows(AccessDeniedException.class, () -> evolution.get(studentId));

        authenticate(UUID.randomUUID(), "Conseiller", "ROLE_CONSEILLER");
        assertThrows(AccessDeniedException.class, () -> evolution.get(studentId));
        assertThrows(AccessDeniedException.class, () -> school.getBulletins(studentId));
    }

    @Test
    void bulletinAccessRequiresAnAdministrator() {
        UUID studentId = UUID.randomUUID();
        authenticate(UUID.randomUUID(), "Ecole", "ROLE_ECOLE");
        assertThrows(AccessDeniedException.class, () -> school.getBulletins(studentId));
        assertThrows(AccessDeniedException.class, () -> school.submitBulletin(null, null));
        assertThrows(AccessDeniedException.class, () -> school.listerEleves(
                (CustomUserDetails) SecurityContextHolder.getContext().getAuthentication().getPrincipal(),
                "2026-2027"));

        authenticate(UUID.randomUUID(), "Administrateur", "ROLE_ADMIN");
        assertDoesNotThrow(() -> school.getBulletins(studentId));
    }

    @Test
    void onlyAnActiveSchoolPartnerCanListItsEnrolledStudents() {
        UUID schoolId = UUID.randomUUID();
        CustomUserDetails schoolUser = authenticate(schoolId, "Ecole", "ROLE_ECOLE");
        when(partnerships.estPartenaire(schoolId)).thenReturn(true);

        assertDoesNotThrow(() -> school.listerEleves(schoolUser, "2026-2027"));

        authenticate(UUID.randomUUID(), "Eleve", "ROLE_ELEVE");
        assertThrows(AccessDeniedException.class, () -> school.listerEleves(schoolUser, "2026-2027"));
    }

    private CustomUserDetails authenticate(UUID trackingId, String type, String role) {
        CustomUserDetails user = mock(CustomUserDetails.class);
        when(user.getTrackingId()).thenReturn(trackingId);
        when(user.getTypeUtilisateur()).thenReturn(type);
        SecurityContextHolder.getContext().setAuthentication(new TestingAuthenticationToken(user, null, role));
        return user;
    }

    @Configuration(proxyBeanMethods = false)
    @EnableMethodSecurity
    static class Config {
        @Bean
        CustomSecurityExpressionRoot security() {
            return new CustomSecurityExpressionRoot(mock(ParentRepository.class), mock(RendezVousRepository.class));
        }

        @Bean
        tg.edtch.activEducation.profil.domain.service.SuiviLyceeService suiviLyceeService() {
            return mock(tg.edtch.activEducation.profil.domain.service.SuiviLyceeService.class);
        }

        @Bean
        EvolutionController evolutionController(tg.edtch.activEducation.profil.domain.service.SuiviLyceeService suivi) {
            return new EvolutionController(mock(StudentEvolutionService.class), mock(RecommendationOrchestrator.class),
                    mock(ScoringConfigService.class), mock(EventEngine.class), suivi);
        }

        @Bean
        SchoolPartnershipService schoolPartnershipService() {
            return mock(SchoolPartnershipService.class);
        }

        @Bean
        SchoolController schoolController(SchoolPartnershipService schoolPartnershipService) {
            return new SchoolController(mock(BulletinHistoryRepository.class), schoolPartnershipService);
        }
    }
}
