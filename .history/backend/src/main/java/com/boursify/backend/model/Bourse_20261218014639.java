package com.boursify.backend.model;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.persistence.*;
import java.time.LocalDate;
import java.time.OffsetDateTime;

@Entity
@Table(name = "bourse")
public class Bourse {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true, length = 255)
    private String titre;

    @Column(nullable = false, columnDefinition = "TEXT")
    private String description;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "organisme_source_id", nullable = false)
    private OrganismeSource organismeSource;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "pays_accueil_id")
    @JsonIgnoreProperties({"hibernateLazyInitializer", "handler"})
    private Pays paysAccueil;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "universite_id")
    @JsonIgnoreProperties({"hibernateLazyInitializer", "handler"})
    private Universite universite;

    @Column(name = "niveau_requis", nullable = false, length = 100)
    private String niveauRequis;

    @Column(length = 100)
    private String duree;

    @Column(name = "langue_requise", length = 255)
    private String langueRequise;

    @Column(length = 150)
    private String montant;

    @Column(name = "historique_ecole", columnDefinition = "TEXT")
    private String historiqueEcole;

    @Column(name = "apport_ecole", columnDefinition = "TEXT")
    private String apportEcole;

    @Column(name = "lien_officiel", nullable = false, length = 500)
    private String lienOfficiel;

    @Column(name = "date_ouverture", nullable = false)
    private LocalDate dateOuverture;

    @Column(name = "date_limite", nullable = false)
    private LocalDate dateLimite;

    @Column(nullable = false, length = 30)
    private String statut;

    @Column(name = "date_verification", nullable = false)
    private OffsetDateTime dateVerification;

    @Column(name = "places_restantes")
    private Integer placesRestantes;

    @Column(name = "date_maj_places")
    private OffsetDateTime dateMajPlaces;

    @Column(name = "date_creation", nullable = false)
    private OffsetDateTime dateCreation = OffsetDateTime.now();

    public Long getId() { return id; }
    public String getTitre() { return titre; }
    public void setTitre(String titre) { this.titre = titre; }
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    public OrganismeSource getOrganismeSource() { return organismeSource; }
    public void setOrganismeSource(OrganismeSource organismeSource) { this.organismeSource = organismeSource; }
    public Pays getPaysAccueil() { return paysAccueil; }
    public void setPaysAccueil(Pays paysAccueil) { this.paysAccueil = paysAccueil; }
    public Universite getUniversite() { return universite; }
    public void setUniversite(Universite universite) { this.universite = universite; }
    public String getNiveauRequis() { return niveauRequis; }
    public void setNiveauRequis(String niveauRequis) { this.niveauRequis = niveauRequis; }
    public String getDuree() { return duree; }
    public void setDuree(String duree) { this.duree = duree; }
    public String getLangueRequise() { return langueRequise; }
    public void setLangueRequise(String langueRequise) { this.langueRequise = langueRequise; }
    public String getMontant() { return montant; }
    public void setMontant(String montant) { this.montant = montant; }
    public String getHistoriqueEcole() { return historiqueEcole; }
    public void setHistoriqueEcole(String historiqueEcole) { this.historiqueEcole = historiqueEcole; }
    public String getApportEcole() { return apportEcole; }
    public void setApportEcole(String apportEcole) { this.apportEcole = apportEcole; }
    public String getLienOfficiel() { return lienOfficiel; }
    public void setLienOfficiel(String lienOfficiel) { this.lienOfficiel = lienOfficiel; }
    public LocalDate getDateOuverture() { return dateOuverture; }
    public void setDateOuverture(LocalDate dateOuverture) { this.dateOuverture = dateOuverture; }
    public LocalDate getDateLimite() { return dateLimite; }
    public void setDateLimite(LocalDate dateLimite) { this.dateLimite = dateLimite; }
    public String getStatut() { return statut; }
    public void setStatut(String statut) { this.statut = statut; }
    public OffsetDateTime getDateVerification() { return dateVerification; }
    public void setDateVerification(OffsetDateTime dateVerification) { this.dateVerification = dateVerification; }
    public Integer getPlacesRestantes() { return placesRestantes; }
    public void setPlacesRestantes(Integer placesRestantes) { this.placesRestantes = placesRestantes; }
    public OffsetDateTime getDateMajPlaces() { return dateMajPlaces; }
    public void setDateMajPlaces(OffsetDateTime dateMajPlaces) { this.dateMajPlaces = dateMajPlaces; }
    public OffsetDateTime getDateCreation() { return dateCreation; }
    public void setDateCreation(OffsetDateTime dateCreation) { this.dateCreation = dateCreation; }
}