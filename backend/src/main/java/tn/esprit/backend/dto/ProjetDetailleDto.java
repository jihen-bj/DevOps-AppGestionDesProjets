package tn.esprit.backend.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import tn.esprit.backend.entity.ProjetDetaille;

import java.time.LocalDate;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ProjetDetailleDto {

    private Long id;
    private String description;
    private String technologie;
    private Double coutProvisoire;
    private LocalDate dateDebut;

    /**
     * Converts this DTO into a {@link ProjetDetaille} entity.
     */
    public ProjetDetaille toEntity() {
        return ProjetDetaille.builder()
                .id(this.id)
                .description(this.description)
                .technologie(this.technologie)
                .coutProvisoire(this.coutProvisoire)
                .dateDebut(this.dateDebut)
                .build();
    }
}
