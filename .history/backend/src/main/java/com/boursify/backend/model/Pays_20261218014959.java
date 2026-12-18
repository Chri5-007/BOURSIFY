package com.boursify.backend.model;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.persistence.*;

@JsonIgnoreProperties({"hibernateLazyInitializer", "handler"})
@Entity
@Table(name = "pays")
public class Pays {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "nom_pays", nullable = false, unique = true, length = 100)
    private String nomPays;

    @Column(name = "code_iso", unique = true, length = 3)
    private String codeIso;

    @Column(columnDefinition = "TEXT")
    private String description;

    public Long getId() { return id; }
    public String getNomPays() { return nomPays; }
    public void setNomPays(String nomPays) { this.nomPays = nomPays; }
    public String getCodeIso() { return codeIso; }
    public void setCodeIso(String codeIso) { this.codeIso = codeIso; }
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
}