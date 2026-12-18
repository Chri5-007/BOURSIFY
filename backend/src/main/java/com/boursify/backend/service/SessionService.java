package com.boursify.backend.service;

import com.boursify.backend.model.Utilisateur;
import com.boursify.backend.repository.UtilisateurRepository;
import org.springframework.stereotype.Service;

import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;

@Service
public class SessionService {
    private final Map<String, Long> sessions = new ConcurrentHashMap<>();
    private final UtilisateurRepository utilisateurRepository;

    public SessionService(UtilisateurRepository utilisateurRepository) {
        this.utilisateurRepository = utilisateurRepository;
    }

    public String createSession(Utilisateur utilisateur) {
        String token = UUID.randomUUID().toString();
        sessions.put(token, utilisateur.getId());
        return token;
    }

    public void invalidate(String token) {
        if (token != null && !token.isBlank()) {
            sessions.remove(token.trim());
        }
    }

    public Optional<Utilisateur> resolveUser(String authHeader, String tokenHeader) {
        String token = extractToken(authHeader, tokenHeader);
        if (token == null) return Optional.empty();
        Long userId = sessions.get(token);
        if (userId == null) return Optional.empty();
        return utilisateurRepository.findById(userId).filter(Utilisateur::isActif);
    }

    public static boolean isAdmin(Utilisateur user) {
        return user != null && user.getRole() != null
                && "ADMINISTRATEUR".equalsIgnoreCase(user.getRole().getNomRole());
    }

    private String extractToken(String authHeader, String tokenHeader) {
        if (tokenHeader != null && !tokenHeader.isBlank()) {
            return tokenHeader.trim();
        }
        if (authHeader != null && authHeader.startsWith("Bearer ")) {
            return authHeader.substring(7).trim();
        }
        return null;
    }
}
