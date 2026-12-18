package com.boursify.backend.model;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.*;
import java.time.OffsetDateTime;

@Entity
@Table(name = "favori")
public class Favori {
    @EmbeddedId
    private FavoriId id;

    @JsonIgnore
    @ManyToOne(fetch = FetchType.LAZY)
    @MapsId("utilisateurId")
    @JoinColumn(name = "utilisateur_id")
    private Utilisateur utilisateur;

    @ManyToOne(fetch = FetchType.EAGER)
    @MapsId("bourseId")
    @JoinColumn(name = "bourse_id")
    private Bourse bourse;

    @Column(name = "date_ajout", nullable = false)
    private OffsetDateTime dateAjout = OffsetDateTime.now();

    public FavoriId getId() { return id; }
    public void setId(FavoriId id) { this.id = id; }
    public Utilisateur getUtilisateur() { return utilisateur; }
    public void setUtilisateur(Utilisateur utilisateur) { this.utilisateur = utilisateur; }
    public Bourse getBourse() { return bourse; }
    public void setBourse(Bourse bourse) { this.bourse = bourse; }
    public OffsetDateTime getDateAjout() { return dateAjout; }
    public void setDateAjout(OffsetDateTime dateAjout) { this.dateAjout = dateAjout; }
}
