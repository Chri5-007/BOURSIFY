package com.boursify.backend.model;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.*;

@Entity
@Table(name = "organisme_source")
public class OrganismeSource {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "nom_organisme", nullable = false, unique = true, length = 200)
    private String nomOrganisme;

    @Column(name = "site_web", length = 500)
    private String siteWeb;

    @JsonIgnore
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "pays_id")
    private Pays pays;

    @Column(name = "est_verifie", nullable = false)
    private boolean estVerifie = false;

    public Long getId() { return id; }
    public String getNomOrganisme() { return nomOrganisme; }
    public void setNomOrganisme(String nomOrganisme) { this.nomOrganisme = nomOrganisme; }
    public String getSiteWeb() { return siteWeb; }
    public void setSiteWeb(String siteWeb) { this.siteWeb = siteWeb; }
    public Pays getPays() { return pays; }
    public void setPays(Pays pays) { this.pays = pays; }
    public boolean isEstVerifie() { return estVerifie; }
    public void setEstVerifie(boolean estVerifie) { this.estVerifie = estVerifie; }
}
