package com.boursify.backend.repository;

import com.boursify.backend.model.Universite;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface UniversiteRepository extends JpaRepository<Universite, Long> {
    List<Universite> findByPaysIdOrderByNomUniversiteAsc(Long paysId);
    List<Universite> findAllByOrderByNomUniversiteAsc();
}
