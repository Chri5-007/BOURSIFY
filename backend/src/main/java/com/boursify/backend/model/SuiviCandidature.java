package com.boursify.backend.model;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.*;
import java.time.OffsetDateTime;

@Entity
@Table(name = "suivi_candidature")
public class SuiviCandidature {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @JsonIgnore
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "utilisateur_id", nullable = false)
    private Utilisateur utilisateur;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "bourse_id", nullable = false)
    private Bourse bourse;

    @Column(nullable = false, length = 30)
    private String statut = "A_PREPARER";

    @Column(columnDefinition = "TEXT")
    private String notes;

    @Column(name = "date_maj", nullable = false)
    private OffsetDateTime dateMaj = OffsetDateTime.now();

    public Long getId() { return id; }
    public Utilisateur getUtilisateur() { return utilisateur; }
    public void setUtilisateur(Utilisateur utilisateur) { this.utilisateur = utilisateur; }
    public Bourse getBourse() { return bourse; }
    public void setBourse(Bourse bourse) { this.bourse = bourse; }
    public String getStatut() { return statut; }
    public void setStatut(String statut) { this.statut = statut; }
    public String getNotes() { return notes; }
    public void setNotes(String notes) { this.notes = notes; }
    public OffsetDateTime getDateMaj() { return dateMaj; }
    public void setDateMaj(OffsetDateTime dateMaj) { this.dateMaj = dateMaj; }
}
