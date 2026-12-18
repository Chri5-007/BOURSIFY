package com.boursify.backend.repository;

import com.boursify.backend.model.JournalAction;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface JournalActionRepository extends JpaRepository<JournalAction, Long> {
    List<JournalAction> findTop50ByOrderByDateActionDesc();
}
