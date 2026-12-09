package tn.esprit.backend.controller;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import tn.esprit.backend.entity.Projet;
import tn.esprit.backend.service.IProjetService;

import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@ExtendWith(MockitoExtension.class)
class ProjetControllerTest {

    private MockMvc mockMvc;

    @Mock
    private IProjetService projetService;

    @InjectMocks
    private ProjetController projetController;

    private Projet projet;

    @BeforeEach
    void setUp() {
        mockMvc = MockMvcBuilders.standaloneSetup(projetController).build();
        projet = Projet.builder().id(1L).sujet("CI/CD Pipeline").build();
    }

    @Test
    void addProjet_shouldReturnSavedEntity() throws Exception {
        when(projetService.addProjet(any(Projet.class))).thenReturn(projet);

        mockMvc.perform(post("/projet/add")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"sujet\":\"CI/CD Pipeline\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(1))
                .andExpect(jsonPath("$.sujet").value("CI/CD Pipeline"));
    }

    @Test
    void updateProjet_shouldReturnUpdatedEntity() throws Exception {
        when(projetService.updateProjet(any(Projet.class))).thenReturn(projet);

        mockMvc.perform(put("/projet/update")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"id\":1,\"sujet\":\"CI/CD Pipeline\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sujet").value("CI/CD Pipeline"));
    }

    @Test
    void deleteProjet_shouldInvokeService() throws Exception {
        mockMvc.perform(delete("/projet/delete/1"))
                .andExpect(status().isOk());

        verify(projetService).deleteProjet(1L);
    }

    @Test
    void getProjetById_shouldReturnEntity() throws Exception {
        when(projetService.getProjetById(1L)).thenReturn(projet);

        mockMvc.perform(get("/projet/get/1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sujet").value("CI/CD Pipeline"));
    }

    @Test
    void getAllProjets_shouldReturnList() throws Exception {
        when(projetService.getAllProjets()).thenReturn(List.of(projet));

        mockMvc.perform(get("/projet/all"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(1));
    }
}
