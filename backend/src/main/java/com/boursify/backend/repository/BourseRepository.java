package com.boursify.backend.repository;

import com.boursify.backend.model.Bourse;
import org.springframework.data.jpa.repository.JpaRepository;
import java.time.LocalDate;
import java.util.List;

public interface BourseRepository extends JpaRepository<Bourse, Long> {
    List<Bourse> findByStatutAndDateLimiteGreaterThanEqualOrderByDateLimiteAsc(String statut, LocalDate date);
    List<Bourse> findByTitreContainingIgnoreCaseAndStatutAndDateLimiteGreaterThanEqualOrderByDateLimiteAsc(
            String titre, String statut, LocalDate date);
    List<Bourse> findByPaysAccueilIdAndStatutAndDateLimiteGreaterThanEqualOrderByDateLimiteAsc(
            Long paysId, String statut, LocalDate date);
    List<Bourse> findAllByOrderByDateCreationDesc();
}
