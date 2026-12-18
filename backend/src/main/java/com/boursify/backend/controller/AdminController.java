package com.boursify.backend.controller;

import com.boursify.backend.model.Bourse;
import com.boursify.backend.model.JournalAction;
import com.boursify.backend.model.OrganismeSource;
import com.boursify.backend.model.Pays;
import com.boursify.backend.model.Universite;
import com.boursify.backend.model.Utilisateur;
import com.boursify.backend.repository.BourseRepository;
import com.boursify.backend.repository.JournalActionRepository;
import com.boursify.backend.repository.OrganismeSourceRepository;
import com.boursify.backend.repository.PaysRepository;
import com.boursify.backend.repository.UniversiteRepository;
import com.boursify.backend.service.SessionService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.Map;
import java.util.Set;

@RestController
@RequestMapping("/api/admin")
public class AdminController {

    private static final Set<String> STATUTS_BOURSE = Set.of("BROUILLON", "OUVERTE", "EXPIREE", "ARCHIVEE");

    private final SessionService sessionService;
    private final BourseRepository bourseRepository;
    private final PaysRepository paysRepository;
    private final UniversiteRepository universiteRepository;
    private final OrganismeSourceRepository organismeRepository;
    private final JournalActionRepository journalRepository;

    public AdminController(SessionService sessionService,
                           BourseRepository bourseRepository,
                           PaysRepository paysRepository,
                           UniversiteRepository universiteRepository,
                           OrganismeSourceRepository organismeRepository,
                           JournalActionRepository journalRepository) {
        this.sessionService = sessionService;
        this.bourseRepository = bourseRepository;
        this.paysRepository = paysRepository;
        this.universiteRepository = universiteRepository;
        this.organismeRepository = organismeRepository;
        this.journalRepository = journalRepository;
    }

    private Utilisateur requireAdmin(String auth, String token) {
        var user = sessionService.resolveUser(auth, token).orElse(null);
        return SessionService.isAdmin(user) ? user : null;
    }

    @GetMapping("/bourses")
    public ResponseEntity<?> listerToutes(@RequestHeader(value = "Authorization", required = false) String auth,
                                          @RequestHeader(value = "X-Auth-Token", required = false) String token) {
        if (requireAdmin(auth, token) == null) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("erreur", "Accès réservé aux administrateurs."));
        }
        return ResponseEntity.ok(bourseRepository.findAllByOrderByDateCreationDesc());
    }

    @GetMapping("/organismes")
    public ResponseEntity<?> listerOrganismes(@RequestHeader(value = "Authorization", required = false) String auth,
                                              @RequestHeader(value = "X-Auth-Token", required = false) String token) {
        if (requireAdmin(auth, token) == null) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("erreur", "Accès réservé aux administrateurs."));
        }
        return ResponseEntity.ok(organismeRepository.findAllByOrderByNomOrganismeAsc());
    }

    @GetMapping("/journal")
    public ResponseEntity<?> listerJournal(@RequestHeader(value = "Authorization", required = false) String auth,
                                           @RequestHeader(value = "X-Auth-Token", required = false) String token) {
        if (requireAdmin(auth, token) == null) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("erreur", "Accès réservé aux administrateurs."));
        }
        return ResponseEntity.ok(journalRepository.findTop50ByOrderByDateActionDesc());
    }

    @PostMapping("/bourses")
    public ResponseEntity<?> creerBourse(@RequestBody Map<String, Object> body,
                                         @RequestHeader(value = "Authorization", required = false) String auth,
                                         @RequestHeader(value = "X-Auth-Token", required = false) String token) {
        Utilisateur admin = requireAdmin(auth, token);
        if (admin == null) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("erreur", "Accès réservé aux administrateurs."));
        }

        String titre = str(body.get("titre"));
        String description = str(body.get("description"));
        String lienOfficiel = str(body.get("lienOfficiel"));
        String niveauRequis = str(body.get("niveauRequis"));
        if (titre.isEmpty() || description.isEmpty() || lienOfficiel.isEmpty() || niveauRequis.isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of("erreur", "Titre, description, niveau et lien officiel requis."));
        }

        Long paysId = body.get("paysId") != null ? Long.valueOf(body.get("paysId").toString()) : null;
        Long univId = body.get("universiteId") != null ? Long.valueOf(body.get("universiteId").toString()) : null;
        Long orgId = body.get("organismeId") != null ? Long.valueOf(body.get("organismeId").toString()) : null;

        Pays pays = paysId != null ? paysRepository.findById(paysId).orElse(null) : null;
        Universite univ = univId != null ? universiteRepository.findById(univId).orElse(null) : null;
        OrganismeSource org = orgId != null
                ? organismeRepository.findById(orgId).orElse(null)
                : organismeRepository.findAllByOrderByNomOrganismeAsc().stream().findFirst().orElse(null);

        if (org == null) {
            return ResponseEntity.badRequest().body(Map.of("erreur", "Aucun organisme source disponible."));
        }

        LocalDate ouverture = body.get("dateOuverture") != null
                ? LocalDate.parse(body.get("dateOuverture").toString())
                : LocalDate.now();
        LocalDate limite = body.get("dateLimite") != null
                ? LocalDate.parse(body.get("dateLimite").toString())
                : LocalDate.now().plusMonths(3);

        Bourse b = new Bourse();
        b.setTitre(titre);
        b.setDescription(description);
        b.setOrganismeSource(org);
        b.setPaysAccueil(pays);
        b.setUniversite(univ);
        b.setNiveauRequis(niveauRequis);
        b.setDuree(str(body.get("duree")));
        b.setLangueRequise(str(body.get("langueRequise")));
        b.setMontant(str(body.get("montant")));
        b.setHistoriqueEcole(str(body.get("historiqueEcole")));
        b.setApportEcole(str(body.get("apportEcole")));
        b.setLienOfficiel(lienOfficiel);
        b.setDateOuverture(ouverture);
        b.setDateLimite(limite);
        b.setStatut("OUVERTE");
        b.setDateVerification(OffsetDateTime.now());
        if (body.get("placesRestantes") != null && !body.get("placesRestantes").toString().isBlank()) {
            b.setPlacesRestantes(Integer.valueOf(body.get("placesRestantes").toString()));
            b.setDateMajPlaces(OffsetDateTime.now());
        }

        Bourse saved = bourseRepository.save(b);
        journaliser(admin, "CREATION_BOURSE", "bourse", saved.getId(), "Publication de : " + saved.getTitre());
        return ResponseEntity.status(HttpStatus.CREATED).body(saved);
    }

    @PutMapping("/bourses/{id}/statut")
    public ResponseEntity<?> changerStatut(@PathVariable Long id,
                                           @RequestBody Map<String, String> body,
                                           @RequestHeader(value = "Authorization", required = false) String auth,
                                           @RequestHeader(value = "X-Auth-Token", required = false) String token) {
        Utilisateur admin = requireAdmin(auth, token);
        if (admin == null) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("erreur", "Accès réservé aux administrateurs."));
        }
        String statut = body.getOrDefault("statut", "").trim();
        if (!STATUTS_BOURSE.contains(statut)) {
            return ResponseEntity.badRequest().body(Map.of("erreur", "Statut invalide."));
        }
        return bourseRepository.findById(id).map(b -> {
            b.setStatut(statut);
            b.setDateVerification(OffsetDateTime.now());
            bourseRepository.save(b);
            journaliser(admin, "MODIF_STATUT", "bourse", b.getId(), b.getTitre() + " -> " + statut);
            return ResponseEntity.ok((Object) b);
        }).orElse(ResponseEntity.notFound().build());
    }

    @DeleteMapping("/bourses/{id}")
    public ResponseEntity<?> supprimerBourse(@PathVariable Long id,
                                             @RequestHeader(value = "Authorization", required = false) String auth,
                                             @RequestHeader(value = "X-Auth-Token", required = false) String token) {
        Utilisateur admin = requireAdmin(auth, token);
        if (admin == null) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("erreur", "Accès réservé aux administrateurs."));
        }
        return bourseRepository.findById(id).map(b -> {
            String titre = b.getTitre();
            bourseRepository.delete(b);
            journaliser(admin, "SUPPRESSION_BOURSE", "bourse", id, "Suppression de : " + titre);
            return ResponseEntity.ok((Object) Map.of("ok", true));
        }).orElse(ResponseEntity.notFound().build());
    }

    private void journaliser(Utilisateur admin, String action, String table, Long cibleId, String details) {
        JournalAction j = new JournalAction();
        j.setAdministrateur(admin);
        j.setAction(action);
        j.setCibleTable(table);
        j.setCibleId(cibleId);
        j.setDetails(details);
        journalRepository.save(j);
    }

    private String str(Object o) {
        return o == null ? "" : o.toString().trim();
    }
}
