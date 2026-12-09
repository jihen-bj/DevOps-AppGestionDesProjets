package tn.esprit.backend.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import tn.esprit.backend.entity.Entreprise;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class EntrepriseDto {

    private Long id;
    private String nom;
    private String adresse;

    /**
     * Converts this DTO into an {@link Entreprise} entity.
     */
    public Entreprise toEntity() {
        return Entreprise.builder()
                .id(this.id)
                .nom(this.nom)
                .adresse(this.adresse)
                .build();
    }
}
