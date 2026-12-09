package tn.esprit.backend.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import tn.esprit.backend.entity.Projet;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ProjetDto {

    private Long id;
    private String sujet;

    /**
     * Converts this DTO into a {@link Projet} entity.
     */
    public Projet toEntity() {
        return Projet.builder()
                .id(this.id)
                .sujet(this.sujet)
                .build();
    }
}
