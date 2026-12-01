package com.stark.vms.service;

import com.stark.vms.model.Driver;
import com.stark.vms.model.Vehicle;
import com.stark.vms.model.VehicleStatus;
import jakarta.persistence.criteria.Join;
import jakarta.persistence.criteria.JoinType;
import jakarta.persistence.criteria.Predicate;
import org.springframework.data.jpa.domain.Specification;

import java.util.ArrayList;
import java.util.List;

public final class VehicleSpecs {

    private VehicleSpecs() {}

    public static Specification<Vehicle> filter(String search, VehicleStatus status, String type) {
        return (root, query, cb) -> {
            List<Predicate> predicates = new ArrayList<>();

            if (search != null && !search.isBlank()) {
                String like = "%" + search.trim().toLowerCase() + "%";
                Join<Vehicle, Driver> driver = root.join("driver", JoinType.LEFT);
                predicates.add(cb.or(
                        cb.like(cb.lower(root.get("vehicleNumber")), like),
                        cb.like(cb.lower(root.get("make")), like),
                        cb.like(cb.lower(root.get("model")), like),
                        cb.like(cb.lower(root.get("ownerName")), like),
                        cb.like(cb.lower(driver.get("name")), like)));
            }
            if (status != null) {
                predicates.add(cb.equal(root.get("status"), status));
            }
            if (type != null && !type.isBlank()) {
                predicates.add(cb.equal(cb.lower(root.get("vehicleType")), type.trim().toLowerCase()));
            }
            return cb.and(predicates.toArray(new Predicate[0]));
        };
    }
}
