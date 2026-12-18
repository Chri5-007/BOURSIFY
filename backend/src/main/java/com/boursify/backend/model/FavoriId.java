package com.boursify.backend.model;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;
import java.io.Serializable;
import java.util.Objects;

@Embeddable
public class FavoriId implements Serializable {
    @Column(name = "utilisateur_id")
    private Long utilisateurId;

    @Column(name = "bourse_id")
    private Long bourseId;

    public FavoriId() {}

    public FavoriId(Long utilisateurId, Long bourseId) {
        this.utilisateurId = utilisateurId;
        this.bourseId = bourseId;
    }

    public Long getUtilisateurId() { return utilisateurId; }
    public void setUtilisateurId(Long utilisateurId) { this.utilisateurId = utilisateurId; }
    public Long getBourseId() { return bourseId; }
    public void setBourseId(Long bourseId) { this.bourseId = bourseId; }

    @Override
    public boolean equals(Object o) {
        if (this == o) return true;
        if (!(o instanceof FavoriId that)) return false;
        return Objects.equals(utilisateurId, that.utilisateurId) && Objects.equals(bourseId, that.bourseId);
    }

    @Override
    public int hashCode() {
        return Objects.hash(utilisateurId, bourseId);
    }
}
