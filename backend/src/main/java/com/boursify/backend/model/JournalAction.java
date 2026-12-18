package com.boursify.backend.model;

import jakarta.persistence.*;
import java.time.OffsetDateTime;

@Entity
@Table(name = "journal_action")
public class JournalAction {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "administrateur_id", nullable = false)
    private Utilisateur administrateur;

    @Column(nullable = false, length = 100)
    private String action;

    @Column(name = "cible_table", nullable = false, length = 100)
    private String cibleTable;

    @Column(name = "cible_id")
    private Long cibleId;

    @Column(columnDefinition = "TEXT")
    private String details;

    @Column(name = "date_action", nullable = false)
    private OffsetDateTime dateAction = OffsetDateTime.now();

    public Long getId() { return id; }
    public Utilisateur getAdministrateur() { return administrateur; }
    public void setAdministrateur(Utilisateur administrateur) { this.administrateur = administrateur; }
    public String getAction() { return action; }
    public void setAction(String action) { this.action = action; }
    public String getCibleTable() { return cibleTable; }
    public void setCibleTable(String cibleTable) { this.cibleTable = cibleTable; }
    public Long getCibleId() { return cibleId; }
    public void setCibleId(Long cibleId) { this.cibleId = cibleId; }
    public String getDetails() { return details; }
    public void setDetails(String details) { this.details = details; }
    public OffsetDateTime getDateAction() { return dateAction; }
    public void setDateAction(OffsetDateTime dateAction) { this.dateAction = dateAction; }
}
