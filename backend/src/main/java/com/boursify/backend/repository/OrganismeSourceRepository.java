package com.boursify.backend.repository;

import com.boursify.backend.model.OrganismeSource;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface OrganismeSourceRepository extends JpaRepository<OrganismeSource, Long> {
    List<OrganismeSource> findAllByOrderByNomOrganismeAsc();
}
