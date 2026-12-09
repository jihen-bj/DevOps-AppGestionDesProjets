package tn.esprit.backend.service.impl;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import tn.esprit.backend.entity.Entreprise;
import tn.esprit.backend.entity.Equipe;
import tn.esprit.backend.entity.Projet;
import tn.esprit.backend.repository.EntrepriseRepository;
import tn.esprit.backend.repository.EquipeRepository;
import tn.esprit.backend.repository.ProjetRepository;

import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class EquipeServiceImplTest {

    @Mock
    private EquipeRepository equipeRepository;

    @Mock
    private EntrepriseRepository entrepriseRepository;

    @Mock
    private ProjetRepository projetRepository;

    @InjectMocks
    private EquipeServiceImpl equipeService;

    private Equipe equipe;
    private Entreprise entreprise;
    private Projet projet;

    @BeforeEach
    void setUp() {
        entreprise = Entreprise.builder().id(10L).nom("Esprit").build();
        projet = Projet.builder().id(20L).sujet("DevOps").build();
        equipe = Equipe.builder()
                .id(1L)
                .nom("Alpha")
                .specialite("Cloud")
                .projets(new ArrayList<>())
                .build();
    }

    @Test
    void addEquipe_shouldSaveAndReturn() {
        when(equipeRepository.save(equipe)).thenReturn(equipe);

        Equipe result = equipeService.addEquipe(equipe);

        assertThat(result).isSameAs(equipe);
        verify(equipeRepository).save(equipe);
    }

    @Test
    void updateEquipe_shouldSaveAndReturn() {
        when(equipeRepository.save(equipe)).thenReturn(equipe);

        Equipe result = equipeService.updateEquipe(equipe);

        assertThat(result).isSameAs(equipe);
        verify(equipeRepository).save(equipe);
    }

    @Test
    void deleteEquipe_shouldDeleteById() {
        equipeService.deleteEquipe(1L);

        verify(equipeRepository).deleteById(1L);
    }

    @Test
    void getEquipeById_whenFound_shouldReturnEntity() {
        when(equipeRepository.findById(1L)).thenReturn(Optional.of(equipe));

        assertThat(equipeService.getEquipeById(1L)).isSameAs(equipe);
    }

    @Test
    void getEquipeById_whenNotFound_shouldReturnNull() {
        when(equipeRepository.findById(99L)).thenReturn(Optional.empty());

        assertThat(equipeService.getEquipeById(99L)).isNull();
    }

    @Test
    void getAllEquipes_shouldReturnList() {
        when(equipeRepository.findAll()).thenReturn(List.of(equipe));

        assertThat(equipeService.getAllEquipes()).containsExactly(equipe);
    }

    @Test
    void getEquipesByEntreprise_shouldReturnList() {
        when(equipeRepository.findByEntrepriseId(10L)).thenReturn(List.of(equipe));

        assertThat(equipeService.getEquipesByEntreprise(10L)).containsExactly(equipe);
    }

    @Test
    void assignEquipeToEntreprise_shouldSetEntrepriseAndSave() {
        when(equipeRepository.findById(1L)).thenReturn(Optional.of(equipe));
        when(entrepriseRepository.findById(10L)).thenReturn(Optional.of(entreprise));
        when(equipeRepository.save(equipe)).thenReturn(equipe);

        Equipe result = equipeService.assignEquipeToEntreprise(1L, 10L);

        assertThat(result.getEntreprise()).isSameAs(entreprise);
        verify(equipeRepository).save(equipe);
    }

    @Test
    void assignEquipeToProjet_shouldAddProjetAndSave() {
        when(equipeRepository.findById(1L)).thenReturn(Optional.of(equipe));
        when(projetRepository.findById(20L)).thenReturn(Optional.of(projet));
        when(equipeRepository.save(equipe)).thenReturn(equipe);

        Equipe result = equipeService.assignEquipeToProjet(1L, 20L);

        assertThat(result.getProjets()).containsExactly(projet);
        verify(equipeRepository).save(equipe);
    }
}
