package com.boursify.backend.controller;

import com.boursify.backend.model.Universite;
import com.boursify.backend.repository.UniversiteRepository;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.net.URI;
import java.text.Normalizer;
import java.util.List;
import java.util.Locale;
import java.util.Map;

@RestController
@RequestMapping("/api/ecoles")
public class UniversiteController {

    private static final Map<String, String> CAMPUS_PHOTOS = Map.ofEntries(
            Map.entry("sorbonne", "/images/ecoles/sorbonne-universite.jpg"),
            Map.entry("sciences po", "/images/ecoles/sciences-po-paris.jpg"),
            Map.entry("ens paris-saclay", "/images/ecoles/ens-paris-saclay.jpg"),
            Map.entry("paris-saclay", "/images/ecoles/universite-paris-saclay.jpg"),
            Map.entry("munich", "/images/ecoles/tum-munich.jpg"),
            Map.entry("humboldt", "/images/ecoles/humboldt-berlin.jpg"),
            Map.entry("rwth aachen", "/images/ecoles/rwth-aachen.jpg"),
            Map.entry("cambridge", "/images/ecoles/cambridge.jpg"),
            Map.entry("oxford", "/images/ecoles/oxford.jpg"),
            Map.entry("london school of economics", "/images/ecoles/lse-london.jpg"),
            Map.entry("toronto", "/images/ecoles/toronto.jpg"),
            Map.entry("mcgill", "/images/ecoles/mcgill.jpg"),
            Map.entry("british columbia", "/images/ecoles/ubc-vancouver.jpg"),
            Map.entry("montreal", "/images/ecoles/udem-montreal.jpg"),
            Map.entry("stanford", "/images/ecoles/stanford.jpg"),
            Map.entry("massachusetts institute of technology", "/images/ecoles/mit.jpg"),
            Map.entry("columbia", "/images/ecoles/columbia.jpg"),
            Map.entry("university of tokyo", "/images/ecoles/utokyo.jpg"),
            Map.entry("kyoto", "/images/ecoles/kyoto.jpg"),
            Map.entry("tokyo institute of technology", "/images/ecoles/titech.jpg"),
            Map.entry("kaist", "/images/ecoles/kaist.jpg"),
            Map.entry("seoul national", "/images/ecoles/snu-seoul.jpg"),
            Map.entry("postech", "/images/ecoles/postech.jpg"),
            Map.entry("tsinghua", "/images/ecoles/tsinghua.jpg"),
            Map.entry("peking", "/images/ecoles/peking-university.jpg"),
            Map.entry("fudan", "/images/ecoles/fudan.jpg"),
            Map.entry("eth zurich", "/images/ecoles/eth-zurich.jpg"),
            Map.entry("epfl", "/images/ecoles/epfl.jpg"),
            Map.entry("geneve", "/images/ecoles/unige.jpg"),
            Map.entry("lausanne", "/images/ecoles/unil.jpg"),
            Map.entry("melbourne", "/images/ecoles/melbourne.jpg"),
            Map.entry("sydney", "/images/ecoles/sydney.jpg"),
            Map.entry("australian national", "/images/ecoles/anu-canberra.jpg")
    );

    private final UniversiteRepository universiteRepository;

    public UniversiteController(UniversiteRepository universiteRepository) {
        this.universiteRepository = universiteRepository;
    }

    @GetMapping
    public List<Universite> listerEcoles(@RequestParam(required = false) Long paysId) {
        if (paysId != null) {
            return universiteRepository.findByPaysIdOrderByNomUniversiteAsc(paysId);
        }
        return universiteRepository.findAllByOrderByNomUniversiteAsc();
    }

    @GetMapping(value = "/{id}/image.svg", produces = "image/svg+xml")
    public ResponseEntity<String> imageEcole(@PathVariable Long id) {
        return universiteRepository.findById(id)
                .map(u -> {
                    String photo = resolveCampusPhoto(u.getNomUniversite());
                    if (photo != null) {
                        return ResponseEntity.status(HttpStatus.FOUND)
                                .header(HttpHeaders.LOCATION, URI.create(photo).toString())
                                .<String>build();
                    }
                    return ResponseEntity.ok(genererSvgCampus(u));
                })
                .orElse(ResponseEntity.notFound().build());
    }

    private String resolveCampusPhoto(String nomUniversite) {
        if (nomUniversite == null) return null;
        String norm = Normalizer.normalize(nomUniversite, Normalizer.Form.NFD)
                .replaceAll("\\p{M}", "")
                .toLowerCase(Locale.ROOT);
        // Check ENS Paris-Saclay before general Paris-Saclay
        if (norm.contains("ens paris-saclay")) {
            return CAMPUS_PHOTOS.get("ens paris-saclay");
        }
        for (Map.Entry<String, String> entry : CAMPUS_PHOTOS.entrySet()) {
            if (!entry.getKey().equals("ens paris-saclay") && norm.contains(entry.getKey())) {
                return entry.getValue();
            }
        }
        return null;
    }

    private String genererSvgCampus(Universite u) {
        String[][] palettes = {
                {"#0F2942", "#0E7C66", "#5FD3B8", "#E6F4F1"},
                {"#1B2A4A", "#2B6CB0", "#90CDF4", "#EBF8FF"},
                {"#231942", "#5E548E", "#E0B1CB", "#F8F7FF"},
                {"#132A13", "#31572C", "#90A955", "#ECF39E"},
                {"#3C1518", "#69140E", "#F2F3AE", "#FFF8E7"}
        };
        int idx = (int) (Math.abs(u.getId()) % palettes.length);
        String[] pal = palettes[idx];

        String nom = escapeXml(u.getNomUniversite());
        String ville = escapeXml(u.getVille() != null ? u.getVille() : "");
        String pays = u.getPays() != null ? escapeXml(u.getPays().getNomPays()) : "";
        String iso = u.getPays() != null && u.getPays().getCodeIso() != null ? escapeXml(u.getPays().getCodeIso()) : "INT";
        String fondation = u.getAnneeFondation() != null ? "Fondée en " + u.getAnneeFondation() : "Campus International";
        String classement = u.getClassement() != null ? escapeXml(u.getClassement()) : "Établissement partenaire";

        return """
                <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 640 280" role="img" aria-label="%s">
                  <defs>
                    <linearGradient id="sky" x1="0" y1="0" x2="1" y2="1">
                      <stop offset="0%%" stop-color="%s"/>
                      <stop offset="100%%" stop-color="%s"/>
                    </linearGradient>
                  </defs>
                  <rect width="640" height="280" fill="url(#sky)"/>
                  <circle cx="540" cy="56" r="34" fill="%s" opacity="0.22"/>
                  <circle cx="540" cy="56" r="18" fill="%s" opacity="0.35"/>
                  <path d="M0 220 Q160 190 320 212 T640 205 L640 280 L0 280 Z" fill="rgba(0,0,0,0.22)"/>
                  <!-- Bâtiment principal du campus -->
                  <rect x="85" y="108" width="470" height="108" rx="6" fill="rgba(255,255,255,0.12)" stroke="rgba(255,255,255,0.25)"/>
                  <polygon points="68,108 320,56 572,108" fill="%s" opacity="0.9"/>
                  <rect x="282" y="64" width="76" height="14" rx="4" fill="%s"/>
                  <!-- Colonnes & fenêtres -->
                  <g fill="%s" opacity="0.82">
                    <rect x="115" y="128" width="26" height="36" rx="3"/>
                    <rect x="160" y="128" width="26" height="36" rx="3"/>
                    <rect x="205" y="128" width="26" height="36" rx="3"/>
                    <rect x="409" y="128" width="26" height="36" rx="3"/>
                    <rect x="454" y="128" width="26" height="36" rx="3"/>
                    <rect x="499" y="128" width="26" height="36" rx="3"/>
                  </g>
                  <!-- Arche d'entrée -->
                  <path d="M292 216 L292 152 A28 28 0 0 1 348 152 L348 216 Z" fill="%s" opacity="0.92"/>
                  <!-- Badge pays & classement -->
                  <rect x="22" y="20" width="54" height="26" rx="13" fill="rgba(0,0,0,0.45)" stroke="rgba(255,255,255,0.3)"/>
                  <text x="49" y="37" text-anchor="middle" fill="#FFFFFF" font-family="Inter,Segoe UI,sans-serif" font-size="12" font-weight="700">%s</text>
                  <rect x="84" y="20" width="250" height="26" rx="13" fill="rgba(0,0,0,0.38)"/>
                  <text x="96" y="37" fill="%s" font-family="Inter,Segoe UI,sans-serif" font-size="11.5" font-weight="600">%s</text>
                  <!-- Bandeau bas -->
                  <rect x="20" y="216" width="600" height="48" rx="10" fill="rgba(10,18,28,0.82)"/>
                  <text x="36" y="238" fill="#FFFFFF" font-family="Inter,Segoe UI,sans-serif" font-size="15.5" font-weight="700">%s</text>
                  <text x="36" y="255" fill="%s" font-family="Inter,Segoe UI,sans-serif" font-size="12">%s · %s · %s</text>
                </svg>
                """.formatted(
                nom, pal[0], pal[1], pal[2], pal[3], pal[2], pal[3], pal[3], pal[0],
                iso, pal[3], classement, nom, pal[2], ville, pays, fondation
        );
    }

    private String escapeXml(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("\"", "&quot;")
                .replace("'", "&apos;");
    }
}
