package com.stark.vms.repository;

import com.stark.vms.model.Vehicle;
import com.stark.vms.model.VehicleStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;

import java.util.Optional;

public interface VehicleRepository extends JpaRepository<Vehicle, Long>, JpaSpecificationExecutor<Vehicle> {
    boolean existsByVehicleNumberIgnoreCase(String vehicleNumber);
    boolean existsByVehicleNumberIgnoreCaseAndIdNot(String vehicleNumber, Long id);

    long countByStatus(VehicleStatus status);
    long countByDriverIsNotNull();
    long countByDriverIsNull();

    boolean existsByDriverIdAndIdNot(Long driverId, Long id);
    Optional<Vehicle> findFirstByDriverId(Long driverId);
}
