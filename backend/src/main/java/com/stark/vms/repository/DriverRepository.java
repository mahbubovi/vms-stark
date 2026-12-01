package com.stark.vms.repository;

import com.stark.vms.model.Driver;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.util.List;

public interface DriverRepository extends JpaRepository<Driver, Long> {
    boolean existsByLicenseNumberIgnoreCase(String licenseNumber);
    boolean existsByLicenseNumberIgnoreCaseAndIdNot(String licenseNumber, Long id);

    @Query("select d from Driver d where lower(d.name) like lower(concat('%', :q, '%')) "
            + "or lower(d.licenseNumber) like lower(concat('%', :q, '%')) "
            + "or lower(d.phone) like lower(concat('%', :q, '%')) order by d.name")
    List<Driver> search(@org.springframework.data.repository.query.Param("q") String q);

    @Query("select d from Driver d where d.id not in (select v.driver.id from Vehicle v where v.driver is not null) order by d.name")
    List<Driver> findUnassigned();
}
