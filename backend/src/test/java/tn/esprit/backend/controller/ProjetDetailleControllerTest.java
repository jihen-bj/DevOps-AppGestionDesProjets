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
import tn.esprit.backend.entity.ProjetDetaille;
import tn.esprit.backend.service.IProjetDetailleService;

import java.time.LocalDate;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@ExtendWith(MockitoExtension.class)
class ProjetDetailleControllerTest {

    private MockMvc mockMvc;

    @Mock
    private IProjetDetailleService projetDetailleService;

    @InjectMocks
    private ProjetDetailleController projetDetailleController;

    private ProjetDetaille projetDetaille;

    @BeforeEach
    void setUp() {
        mockMvc = MockMvcBuilders.standaloneSetup(projetDetailleController).build();
        projetDetaille = ProjetDetaille.builder()
                .id(1L)
                .description("Docker & Jenkins")
                .technologie("Spring Boot")
                .coutProvisoire(1500.0)
                .dateDebut(LocalDate.of(2026, 1, 15))
                .build();
    }

    @Test
    void addProjetDetaille_shouldReturnSavedEntity() throws Exception {
        when(projetDetailleService.addProjetDetaille(any(ProjetDetaille.class))).thenReturn(projetDetaille);

        mockMvc.perform(post("/projet-detaille/add")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"description\":\"Docker & Jenkins\",\"technologie\":\"Spring Boot\",\"coutProvisoire\":1500.0,\"dateDebut\":\"2026-01-15\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(1))
                .andExpect(jsonPath("$.technologie").value("Spring Boot"));
    }

    @Test
    void updateProjetDetaille_shouldReturnUpdatedEntity() throws Exception {
        when(projetDetailleService.updateProjetDetaille(any(ProjetDetaille.class))).thenReturn(projetDetaille);

        mockMvc.perform(put("/projet-detaille/update")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"id\":1,\"description\":\"Docker & Jenkins\",\"technologie\":\"Spring Boot\",\"coutProvisoire\":1500.0,\"dateDebut\":\"2026-01-15\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.description").value("Docker & Jenkins"));
    }

    @Test
    void deleteProjetDetaille_shouldInvokeService() throws Exception {
        mockMvc.perform(delete("/projet-detaille/delete/1"))
                .andExpect(status().isOk());

        verify(projetDetailleService).deleteProjetDetaille(1L);
    }

    @Test
    void getProjetDetailleById_shouldReturnEntity() throws Exception {
        when(projetDetailleService.getProjetDetailleById(1L)).thenReturn(projetDetaille);

        mockMvc.perform(get("/projet-detaille/get/1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(1));
    }

    @Test
    void getAllProjetsDetailles_shouldReturnList() throws Exception {
        when(projetDetailleService.getAllProjetsDetailles()).thenReturn(List.of(projetDetaille));

        mockMvc.perform(get("/projet-detaille/all"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(1));
    }

    @Test
    void getProjetDetaillesByProjet_shouldReturnList() throws Exception {
        when(projetDetailleService.getProjetDetaillesByProjet(5L)).thenReturn(List.of(projetDetaille));

        mockMvc.perform(get("/projet-detaille/by-projet/5"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(1));
    }

    @Test
    void assignProjetDetailleToProjet_shouldReturnUpdatedEntity() throws Exception {
        when(projetDetailleService.assignProjetDetailleToProjet(1L, 5L)).thenReturn(projetDetaille);

        mockMvc.perform(put("/projet-detaille/assign-projet/1/5"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(1));
    }
}
