package tn.esprit.backend.service.impl;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import tn.esprit.backend.entity.Projet;
import tn.esprit.backend.entity.ProjetDetaille;
import tn.esprit.backend.repository.ProjetDetailleRepository;
import tn.esprit.backend.repository.ProjetRepository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ProjetDetailleServiceImplTest {

    @Mock
    private ProjetDetailleRepository projetDetailleRepository;

    @Mock
    private ProjetRepository projetRepository;

    @InjectMocks
    private ProjetDetailleServiceImpl projetDetailleService;

    private ProjetDetaille projetDetaille;
    private Projet projet;

    @BeforeEach
    void setUp() {
        projet = Projet.builder().id(5L).sujet("DevOps").build();
        projetDetaille = ProjetDetaille.builder()
                .id(1L)
                .description("Docker & Jenkins")
                .technologie("Spring Boot")
                .coutProvisoire(1500.0)
                .dateDebut(LocalDate.of(2026, 1, 15))
                .build();
    }

    @Test
    void addProjetDetaille_shouldSaveAndReturn() {
        when(projetDetailleRepository.save(projetDetaille)).thenReturn(projetDetaille);

        assertThat(projetDetailleService.addProjetDetaille(projetDetaille)).isSameAs(projetDetaille);
        verify(projetDetailleRepository).save(projetDetaille);
    }

    @Test
    void updateProjetDetaille_shouldSaveAndReturn() {
        when(projetDetailleRepository.save(projetDetaille)).thenReturn(projetDetaille);

        assertThat(projetDetailleService.updateProjetDetaille(projetDetaille)).isSameAs(projetDetaille);
        verify(projetDetailleRepository).save(projetDetaille);
    }

    @Test
    void deleteProjetDetaille_shouldDeleteById() {
        projetDetailleService.deleteProjetDetaille(1L);

        verify(projetDetailleRepository).deleteById(1L);
    }

    @Test
    void getProjetDetailleById_whenFound_shouldReturnEntity() {
        when(projetDetailleRepository.findById(1L)).thenReturn(Optional.of(projetDetaille));

        assertThat(projetDetailleService.getProjetDetailleById(1L)).isSameAs(projetDetaille);
    }

    @Test
    void getProjetDetailleById_whenNotFound_shouldReturnNull() {
        when(projetDetailleRepository.findById(99L)).thenReturn(Optional.empty());

        assertThat(projetDetailleService.getProjetDetailleById(99L)).isNull();
    }

    @Test
    void getAllProjetsDetailles_shouldReturnList() {
        when(projetDetailleRepository.findAll()).thenReturn(List.of(projetDetaille));

        assertThat(projetDetailleService.getAllProjetsDetailles()).containsExactly(projetDetaille);
    }

    @Test
    void getProjetDetaillesByProjet_shouldReturnList() {
        when(projetDetailleRepository.findByProjetId(5L)).thenReturn(List.of(projetDetaille));

        assertThat(projetDetailleService.getProjetDetaillesByProjet(5L)).containsExactly(projetDetaille);
    }

    @Test
    void assignProjetDetailleToProjet_shouldSetProjetAndSave() {
        when(projetDetailleRepository.findById(1L)).thenReturn(Optional.of(projetDetaille));
        when(projetRepository.findById(5L)).thenReturn(Optional.of(projet));
        when(projetDetailleRepository.save(projetDetaille)).thenReturn(projetDetaille);

        ProjetDetaille result = projetDetailleService.assignProjetDetailleToProjet(1L, 5L);

        assertThat(result.getProjet()).isSameAs(projet);
        verify(projetDetailleRepository).save(projetDetaille);
    }
}
