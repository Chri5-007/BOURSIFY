package com.boursify.backend.controller;

import com.boursify.backend.model.Role;
import com.boursify.backend.model.Utilisateur;
import com.boursify.backend.repository.RoleRepository;
import com.boursify.backend.repository.UtilisateurRepository;
import com.boursify.backend.service.PasswordUtil;
import com.boursify.backend.service.SessionService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.LinkedHashMap;
import java.util.Map;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final UtilisateurRepository utilisateurRepository;
    private final RoleRepository roleRepository;
    private final SessionService sessionService;

    public AuthController(UtilisateurRepository utilisateurRepository,
                          RoleRepository roleRepository,
                          SessionService sessionService) {
        this.utilisateurRepository = utilisateurRepository;
        this.roleRepository = roleRepository;
        this.sessionService = sessionService;
    }

    @PostMapping("/login")
    public ResponseEntity<?> login(@RequestBody Map<String, String> body) {
        String email = body.getOrDefault("email", "").trim();
        String motDePasse = body.getOrDefault("motDePasse", "");
        if (email.isEmpty() || motDePasse.isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of("erreur", "Email et mot de passe requis."));
        }

        return utilisateurRepository.findByEmailIgnoreCase(email)
                .filter(Utilisateur::isActif)
                .filter(u -> PasswordUtil.matches(motDePasse, u.getMotDePasseHash()))
                .map(u -> {
                    String token = sessionService.createSession(u);
                    return ResponseEntity.ok((Object) toUserPayload(u, token));
                })
                .orElseGet(() -> ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                        .body(Map.of("erreur", "Identifiants invalides ou compte inactif.")));
    }

    @PostMapping("/register")
    public ResponseEntity<?> register(@RequestBody Map<String, String> body) {
        String email = body.getOrDefault("email", "").trim();
        String motDePasse = body.getOrDefault("motDePasse", "");
        String nom = body.getOrDefault("nom", "").trim();
        String prenom = body.getOrDefault("prenom", "").trim();
        String niveauEtude = body.getOrDefault("niveauEtude", "Master").trim();
        String domaineEtude = body.getOrDefault("domaineEtude", "").trim();

        if (email.isEmpty() || motDePasse.length() < 6 || nom.isEmpty() || prenom.isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of(
                    "erreur", "Nom, prénom, email valide et mot de passe (6+ caractères) sont requis."));
        }
        if (utilisateurRepository.existsByEmailIgnoreCase(email)) {
            return ResponseEntity.status(HttpStatus.CONFLICT)
                    .body(Map.of("erreur", "Un compte existe déjà avec cet email."));
        }

        Role roleEtudiant = roleRepository.findByNomRole("ETUDIANT")
                .orElseGet(() -> roleRepository.findByNomRole("UTILISATEUR")
                        .orElseThrow(() -> new IllegalStateException("Rôle ETUDIANT introuvable en base.")));

        Utilisateur u = new Utilisateur();
        u.setEmail(email.toLowerCase());
        u.setMotDePasseHash(PasswordUtil.hash(motDePasse));
        u.setNom(nom);
        u.setPrenom(prenom);
        u.setNiveauEtude(niveauEtude);
        u.setDomaineEtude(domaineEtude);
        u.setRole(roleEtudiant);
        u.setActif(true);
        utilisateurRepository.save(u);

        String token = sessionService.createSession(u);
        return ResponseEntity.status(HttpStatus.CREATED).body(toUserPayload(u, token));
    }

    @GetMapping("/me")
    public ResponseEntity<?> me(@RequestHeader(value = "Authorization", required = false) String auth,
                                @RequestHeader(value = "X-Auth-Token", required = false) String token) {
        return sessionService.resolveUser(auth, token)
                .map(u -> ResponseEntity.ok((Object) toUserPayload(u, null)))
                .orElseGet(() -> ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                        .body(Map.of("erreur", "Session expirée ou non authentifiée.")));
    }

    @PostMapping("/logout")
    public ResponseEntity<?> logout(@RequestHeader(value = "Authorization", required = false) String auth,
                                    @RequestHeader(value = "X-Auth-Token", required = false) String token) {
        if (token != null) sessionService.invalidate(token);
        if (auth != null && auth.startsWith("Bearer ")) sessionService.invalidate(auth.substring(7));
        return ResponseEntity.ok(Map.of("ok", true));
    }

    private Map<String, Object> toUserPayload(Utilisateur u, String token) {
        Map<String, Object> map = new LinkedHashMap<>();
        if (token != null) map.put("token", token);
        map.put("id", u.getId());
        map.put("email", u.getEmail());
        map.put("nom", u.getNom());
        map.put("prenom", u.getPrenom());
        map.put("role", u.getRole().getNomRole());
        map.put("estAdmin", SessionService.isAdmin(u));
        map.put("niveauEtude", u.getNiveauEtude());
        map.put("domaineEtude", u.getDomaineEtude());
        return map;
    }
}
