package com.stark.vms.repository;

import com.stark.vms.model.VehicleDocument;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDate;
import java.util.List;

public interface VehicleDocumentRepository extends JpaRepository<VehicleDocument, Long> {
    List<VehicleDocument> findByVehicleIdOrderByUploadedAtDesc(Long vehicleId);
    List<VehicleDocument> findByVehicleId(Long vehicleId);

    long countByExpiryDateBefore(LocalDate date);
    long countByExpiryDateBetween(LocalDate from, LocalDate to);
    List<VehicleDocument> findByExpiryDateLessThanEqualOrderByExpiryDateAsc(LocalDate date, Pageable pageable);
}
