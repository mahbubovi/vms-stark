package com.stark.vms.repository;

import com.stark.vms.model.MaintenanceRecord;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

public interface MaintenanceRecordRepository extends JpaRepository<MaintenanceRecord, Long> {
    List<MaintenanceRecord> findByVehicleIdOrderByServiceDateDescIdDesc(Long vehicleId);
    List<MaintenanceRecord> findByVehicleId(Long vehicleId);
    List<MaintenanceRecord> findTop5ByOrderByServiceDateDescIdDesc();

    long countByServiceDateBetween(LocalDate from, LocalDate to);

    @Query("select sum(m.cost) from MaintenanceRecord m")
    BigDecimal totalCost();

    @Query("select sum(m.cost) from MaintenanceRecord m where m.serviceDate between :from and :to")
    BigDecimal costBetween(@Param("from") LocalDate from, @Param("to") LocalDate to);

    @Query("select m.maintenanceType, count(m), sum(m.cost) from MaintenanceRecord m "
            + "group by m.maintenanceType order by sum(m.cost) desc")
    List<Object[]> statsByType();
}
