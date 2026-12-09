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
import tn.esprit.backend.entity.Equipe;
import tn.esprit.backend.service.IEquipeService;

import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@ExtendWith(MockitoExtension.class)
class EquipeControllerTest {

    private MockMvc mockMvc;

    @Mock
    private IEquipeService equipeService;

    @InjectMocks
    private EquipeController equipeController;

    private Equipe equipe;

    @BeforeEach
    void setUp() {
        mockMvc = MockMvcBuilders.standaloneSetup(equipeController).build();
        equipe = Equipe.builder().id(1L).nom("Alpha").specialite("Cloud").build();
    }

    @Test
    void addEquipe_shouldReturnSavedEntity() throws Exception {
        when(equipeService.addEquipe(any(Equipe.class))).thenReturn(equipe);

        mockMvc.perform(post("/equipe/add")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"nom\":\"Alpha\",\"specialite\":\"Cloud\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(1))
                .andExpect(jsonPath("$.nom").value("Alpha"));
    }

    @Test
    void updateEquipe_shouldReturnUpdatedEntity() throws Exception {
        when(equipeService.updateEquipe(any(Equipe.class))).thenReturn(equipe);

        mockMvc.perform(put("/equipe/update")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"id\":1,\"nom\":\"Alpha\",\"specialite\":\"Cloud\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.specialite").value("Cloud"));
    }

    @Test
    void deleteEquipe_shouldInvokeService() throws Exception {
        mockMvc.perform(delete("/equipe/delete/1"))
                .andExpect(status().isOk());

        verify(equipeService).deleteEquipe(1L);
    }

    @Test
    void getEquipeById_shouldReturnEntity() throws Exception {
        when(equipeService.getEquipeById(1L)).thenReturn(equipe);

        mockMvc.perform(get("/equipe/get/1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.nom").value("Alpha"));
    }

    @Test
    void getAllEquipes_shouldReturnList() throws Exception {
        when(equipeService.getAllEquipes()).thenReturn(List.of(equipe));

        mockMvc.perform(get("/equipe/all"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(1));
    }

    @Test
    void getEquipesByEntreprise_shouldReturnList() throws Exception {
        when(equipeService.getEquipesByEntreprise(10L)).thenReturn(List.of(equipe));

        mockMvc.perform(get("/equipe/by-entreprise/10"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].nom").value("Alpha"));
    }

    @Test
    void assignEquipeToEntreprise_shouldReturnUpdatedEntity() throws Exception {
        when(equipeService.assignEquipeToEntreprise(1L, 10L)).thenReturn(equipe);

        mockMvc.perform(put("/equipe/assign-entreprise/1/10"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(1));
    }

    @Test
    void assignEquipeToProjet_shouldReturnUpdatedEntity() throws Exception {
        when(equipeService.assignEquipeToProjet(1L, 20L)).thenReturn(equipe);

        mockMvc.perform(put("/equipe/assign-projet/1/20"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(1));
    }
}
