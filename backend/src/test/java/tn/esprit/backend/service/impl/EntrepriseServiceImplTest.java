package tn.esprit.backend.service.impl;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import tn.esprit.backend.entity.Entreprise;
import tn.esprit.backend.repository.EntrepriseRepository;

import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class EntrepriseServiceImplTest {

    @Mock
    private EntrepriseRepository entrepriseRepository;

    @InjectMocks
    private EntrepriseServiceImpl entrepriseService;

    private Entreprise entreprise;

    @BeforeEach
    void setUp() {
        entreprise = Entreprise.builder()
                .id(1L)
                .nom("Esprit")
                .adresse("Ariana")
                .build();
    }

    @Test
    void addEntreprise_shouldSaveAndReturn() {
        when(entrepriseRepository.save(entreprise)).thenReturn(entreprise);

        Entreprise result = entrepriseService.addEntreprise(entreprise);

        assertThat(result).isSameAs(entreprise);
        verify(entrepriseRepository).save(entreprise);
    }

    @Test
    void updateEntreprise_shouldSaveAndReturn() {
        when(entrepriseRepository.save(entreprise)).thenReturn(entreprise);

        Entreprise result = entrepriseService.updateEntreprise(entreprise);

        assertThat(result).isSameAs(entreprise);
        verify(entrepriseRepository).save(entreprise);
    }

    @Test
    void deleteEntreprise_shouldDeleteById() {
        entrepriseService.deleteEntreprise(1L);

        verify(entrepriseRepository).deleteById(1L);
    }

    @Test
    void getEntrepriseById_whenFound_shouldReturnEntity() {
        when(entrepriseRepository.findById(1L)).thenReturn(Optional.of(entreprise));

        Entreprise result = entrepriseService.getEntrepriseById(1L);

        assertThat(result).isSameAs(entreprise);
    }

    @Test
    void getEntrepriseById_whenNotFound_shouldReturnNull() {
        when(entrepriseRepository.findById(99L)).thenReturn(Optional.empty());

        Entreprise result = entrepriseService.getEntrepriseById(99L);

        assertThat(result).isNull();
    }

    @Test
    void getAllEntreprises_shouldReturnList() {
        when(entrepriseRepository.findAll()).thenReturn(List.of(entreprise));

        List<Entreprise> result = entrepriseService.getAllEntreprises();

        assertThat(result).containsExactly(entreprise);
    }
}
