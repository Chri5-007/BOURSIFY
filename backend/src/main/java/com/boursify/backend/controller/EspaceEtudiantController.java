package com.boursify.backend.controller;

import com.boursify.backend.model.Bourse;
import com.boursify.backend.model.Favori;
import com.boursify.backend.model.FavoriId;
import com.boursify.backend.model.SuiviCandidature;
import com.boursify.backend.model.Utilisateur;
import com.boursify.backend.repository.BourseRepository;
import com.boursify.backend.repository.FavoriRepository;
import com.boursify.backend.repository.SuiviCandidatureRepository;
import com.boursify.backend.service.SessionService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.OffsetDateTime;
import java.util.Map;
import java.util.Set;

@RestController
@RequestMapping("/api/etudiant")
public class EspaceEtudiantController {

    private static final Set<String> STATUTS_VALIDES = Set.of(
            "A_PREPARER", "EN_COURS", "SOUMISE", "ACCEPTEE", "REFUSEE"
    );

    private final SessionService sessionService;
    private final FavoriRepository favoriRepository;
    private final SuiviCandidatureRepository suiviRepository;
    private final BourseRepository bourseRepository;

    public EspaceEtudiantController(SessionService sessionService,
                                    FavoriRepository favoriRepository,
                                    SuiviCandidatureRepository suiviRepository,
                                    BourseRepository bourseRepository) {
        this.sessionService = sessionService;
        this.favoriRepository = favoriRepository;
        this.suiviRepository = suiviRepository;
        this.bourseRepository = bourseRepository;
    }

    @GetMapping("/favoris")
    public ResponseEntity<?> listerFavoris(@RequestHeader(value = "Authorization", required = false) String auth,
                                           @RequestHeader(value = "X-Auth-Token", required = false) String token) {
        return sessionService.resolveUser(auth, token)
                .map(u -> ResponseEntity.ok((Object) favoriRepository.findByUtilisateurIdOrderByDateAjoutDesc(u.getId())))
                .orElseGet(() -> ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(Map.of("erreur", "Connexion requise.")));
    }

    @PostMapping("/favoris/{bourseId}")
    public ResponseEntity<?> ajouterFavori(@PathVariable Long bourseId,
                                           @RequestHeader(value = "Authorization", required = false) String auth,
                                           @RequestHeader(value = "X-Auth-Token", required = false) String token) {
        var userOpt = sessionService.resolveUser(auth, token);
        if (userOpt.isEmpty()) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(Map.of("erreur", "Connexion requise."));
        }
        Utilisateur user = userOpt.get();
        Bourse bourse = bourseRepository.findById(bourseId).orElse(null);
        if (bourse == null) {
            return ResponseEntity.notFound().build();
        }
        FavoriId id = new FavoriId(user.getId(), bourseId);
        if (!favoriRepository.existsById(id)) {
            Favori f = new Favori();
            f.setId(id);
            f.setUtilisateur(user);
            f.setBourse(bourse);
            favoriRepository.save(f);
        }
        return ResponseEntity.ok(Map.of("ok", true));
    }

    @DeleteMapping("/favoris/{bourseId}")
    public ResponseEntity<?> retirerFavori(@PathVariable Long bourseId,
                                           @RequestHeader(value = "Authorization", required = false) String auth,
                                           @RequestHeader(value = "X-Auth-Token", required = false) String token) {
        var userOpt = sessionService.resolveUser(auth, token);
        if (userOpt.isEmpty()) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(Map.of("erreur", "Connexion requise."));
        }
        FavoriId id = new FavoriId(userOpt.get().getId(), bourseId);
        if (favoriRepository.existsById(id)) {
            favoriRepository.deleteById(id);
        }
        return ResponseEntity.ok(Map.of("ok", true));
    }

    @GetMapping("/suivis")
    public ResponseEntity<?> listerSuivis(@RequestHeader(value = "Authorization", required = false) String auth,
                                          @RequestHeader(value = "X-Auth-Token", required = false) String token) {
        return sessionService.resolveUser(auth, token)
                .map(u -> ResponseEntity.ok((Object) suiviRepository.findByUtilisateurIdOrderByDateMajDesc(u.getId())))
                .orElseGet(() -> ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(Map.of("erreur", "Connexion requise.")));
    }

    @PostMapping("/suivis")
    public ResponseEntity<?> enregistrerSuivi(@RequestBody Map<String, Object> body,
                                              @RequestHeader(value = "Authorization", required = false) String auth,
                                              @RequestHeader(value = "X-Auth-Token", required = false) String token) {
        var userOpt = sessionService.resolveUser(auth, token);
        if (userOpt.isEmpty()) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(Map.of("erreur", "Connexion requise."));
        }
        Utilisateur user = userOpt.get();
        if (body.get("bourseId") == null) {
            return ResponseEntity.badRequest().body(Map.of("erreur", "bourseId requis."));
        }
        Long bourseId = Long.valueOf(body.get("bourseId").toString());
        String statut = body.getOrDefault("statut", "A_PREPARER").toString();
        if (!STATUTS_VALIDES.contains(statut)) {
            return ResponseEntity.badRequest().body(Map.of("erreur", "Statut de candidature invalide."));
        }
        String notes = body.get("notes") != null ? body.get("notes").toString() : "";

        Bourse bourse = bourseRepository.findById(bourseId).orElse(null);
        if (bourse == null) {
            return ResponseEntity.notFound().build();
        }

        SuiviCandidature suivi = suiviRepository.findByUtilisateurIdAndBourseId(user.getId(), bourseId)
                .orElseGet(() -> {
                    SuiviCandidature s = new SuiviCandidature();
                    s.setUtilisateur(user);
                    s.setBourse(bourse);
                    return s;
                });
        suivi.setStatut(statut);
        suivi.setNotes(notes);
        suivi.setDateMaj(OffsetDateTime.now());
        suiviRepository.save(suivi);
        return ResponseEntity.ok(suivi);
    }
}
