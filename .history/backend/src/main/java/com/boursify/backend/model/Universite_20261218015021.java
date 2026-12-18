package com.boursify.backend.model;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.persistence.*;

@JsonIgnoreProperties({"hibernateLazyInitializer", "handler"})
@Entity
@Table(name = "universite")
public class Universite {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "nom_universite", nullable = false, unique = true, length = 200)
    private String nomUniversite;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "pays_id", nullable = false)
    private Pays pays;

    @Column(length = 100)
    private String ville;

    @Column(name = "site_web", length = 500)
    private String siteWeb;

    @Column(name = "image_url", length = 500)
    private String imageUrl;

    @Column(columnDefinition = "TEXT")
    private String commentaire;

    @Column(length = 120)
    private String classement;

    @Column(name = "annee_fondation")
    private Integer anneeFondation;

    @Column(name = "nombre_etudiants", length = 80)
    private String nombreEtudiants;

    @Column(name = "points_forts", columnDefinition = "TEXT")
    private String pointsForts;

    public Long getId() { return id; }
    public String getNomUniversite() { return nomUniversite; }
    public void setNomUniversite(String nomUniversite) { this.nomUniversite = nomUniversite; }
    public Pays getPays() { return pays; }
    public void setPays(Pays pays) { this.pays = pays; }
    public String getVille() { return ville; }
    public void setVille(String ville) { this.ville = ville; }
    public String getSiteWeb() { return siteWeb; }
    public void setSiteWeb(String siteWeb) { this.siteWeb = siteWeb; }
    public String getImageUrl() { return imageUrl; }
    public void setImageUrl(String imageUrl) { this.imageUrl = imageUrl; }
    public String getCommentaire() { return commentaire; }
    public void setCommentaire(String commentaire) { this.commentaire = commentaire; }
    public String getClassement() { return classement; }
    public void setClassement(String classement) { this.classement = classement; }
    public Integer getAnneeFondation() { return anneeFondation; }
    public void setAnneeFondation(Integer anneeFondation) { this.anneeFondation = anneeFondation; }
    public String getNombreEtudiants() { return nombreEtudiants; }
    public void setNombreEtudiants(String nombreEtudiants) { this.nombreEtudiants = nombreEtudiants; }
    public String getPointsForts() { return pointsForts; }
    public void setPointsForts(String pointsForts) { this.pointsForts = pointsForts; }
}