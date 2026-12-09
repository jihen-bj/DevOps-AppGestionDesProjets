package tn.esprit.backend.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import tn.esprit.backend.entity.Equipe;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class EquipeDto {

    private Long id;
    private String nom;
    private String specialite;

    /**
     * Converts this DTO into an {@link Equipe} entity.
     */
    public Equipe toEntity() {
        return Equipe.builder()
                .id(this.id)
                .nom(this.nom)
                .specialite(this.specialite)
                .build();
    }
}
