package com.boursify.backend.controller;

import com.boursify.backend.model.Pays;
import com.boursify.backend.repository.PaysRepository;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/pays")
public class PaysController {

    private final PaysRepository paysRepository;

    public PaysController(PaysRepository paysRepository) {
        this.paysRepository = paysRepository;
    }

    @GetMapping
    public List<Pays> listerPays() {
        return paysRepository.findAll();
    }
}
