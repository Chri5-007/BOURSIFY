package com.boursify.backend.repository;

import com.boursify.backend.model.Favori;
import com.boursify.backend.model.FavoriId;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface FavoriRepository extends JpaRepository<Favori, FavoriId> {
    List<Favori> findByUtilisateurIdOrderByDateAjoutDesc(Long utilisateurId);
}
