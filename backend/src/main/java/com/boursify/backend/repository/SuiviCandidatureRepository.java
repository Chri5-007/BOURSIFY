package com.boursify.backend.repository;

import com.boursify.backend.model.SuiviCandidature;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface SuiviCandidatureRepository extends JpaRepository<SuiviCandidature, Long> {
    List<SuiviCandidature> findByUtilisateurIdOrderByDateMajDesc(Long utilisateurId);
    Optional<SuiviCandidature> findByUtilisateurIdAndBourseId(Long utilisateurId, Long bourseId);
}
