package com.boursify.backend.controller;

import com.boursify.backend.model.Bourse;
import com.boursify.backend.repository.BourseRepository;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.List;

@RestController
@RequestMapping("/api/bourses")
public class BourseController {

    private final BourseRepository bourseRepository;

    public BourseController(BourseRepository bourseRepository) {
        this.bourseRepository = bourseRepository;
    }

    @GetMapping
    public List<Bourse> listerBoursesOuvertes(@RequestParam(required = false) String q,
                                              @RequestParam(required = false) Long paysId,
                                              @RequestParam(required = false) String niveau) {
        LocalDate aujourdHui = LocalDate.now();
        List<Bourse> base;
        if (paysId != null) {
            base = bourseRepository.findByPaysAccueilIdAndStatutAndDateLimiteGreaterThanEqualOrderByDateLimiteAsc(
                    paysId, "OUVERTE", aujourdHui);
        } else {
            base = bourseRepository.findByStatutAndDateLimiteGreaterThanEqualOrderByDateLimiteAsc(
                    "OUVERTE", aujourdHui);
        }

        String query = q != null ? q.trim().toLowerCase() : "";
        String niv = niveau != null ? niveau.trim().toLowerCase() : "";

        return base.stream()
                .filter(b -> query.isEmpty()
                        || b.getTitre().toLowerCase().contains(query)
                        || b.getDescription().toLowerCase().contains(query)
                        || (b.getUniversite() != null && b.getUniversite().getNomUniversite().toLowerCase().contains(query))
                        || (b.getPaysAccueil() != null && b.getPaysAccueil().getNomPays().toLowerCase().contains(query)))
                .filter(b -> niv.isEmpty() || b.getNiveauRequis().toLowerCase().contains(niv))
                .toList();
    }

    @GetMapping("/{id}")
    public ResponseEntity<Bourse> obtenirBourse(@PathVariable Long id) {
        return bourseRepository.findById(id)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }
}
