package com.stark.vms.service;

import com.stark.vms.model.VehicleStatus;
import com.stark.vms.repository.*;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.*;

@Service
public class DashboardService {

    private final VehicleRepository vehicles;
    private final DriverRepository drivers;
    private final VehicleDocumentRepository documents;
    private final MaintenanceRecordRepository maintenance;

    public DashboardService(VehicleRepository vehicles, DriverRepository drivers,
                            VehicleDocumentRepository documents, MaintenanceRecordRepository maintenance) {
        this.vehicles = vehicles;
        this.drivers = drivers;
        this.documents = documents;
        this.maintenance = maintenance;
    }

    private static BigDecimal nz(BigDecimal v) {
        return v == null ? BigDecimal.ZERO : v;
    }

    public Map<String, Object> summary() {
        LocalDate today = LocalDate.now();
        LocalDate soon = today.plusDays(com.stark.vms.model.VehicleDocument.EXPIRING_SOON_DAYS);
        LocalDate monthStart = today.withDayOfMonth(1);
        LocalDate monthEnd = today.withDayOfMonth(today.lengthOfMonth());

        Map<String, Object> v = new LinkedHashMap<>();
        v.put("total", vehicles.count());
        v.put("active", vehicles.countByStatus(VehicleStatus.ACTIVE));
        v.put("inactive", vehicles.countByStatus(VehicleStatus.INACTIVE));
        v.put("maintenance", vehicles.countByStatus(VehicleStatus.MAINTENANCE));
        v.put("withDriver", vehicles.countByDriverIsNotNull());
        v.put("withoutDriver", vehicles.countByDriverIsNull());

        long totalDocs = documents.count();
        long expired = documents.countByExpiryDateBefore(today);
        long expiring = documents.countByExpiryDateBetween(today, soon);
        Map<String, Object> d = new LinkedHashMap<>();
        d.put("total", totalDocs);
        d.put("expired", expired);
        d.put("expiringSoon", expiring);
        d.put("valid", totalDocs - expired - expiring);
        d.put("attention", documents.findByExpiryDateLessThanEqualOrderByExpiryDateAsc(soon, PageRequest.of(0, 10)));

        List<Map<String, Object>> byType = new ArrayList<>();
        for (Object[] row : maintenance.statsByType()) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("type", row[0]);
            m.put("count", row[1]);
            m.put("cost", row[2]);
            byType.add(m);
        }
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("totalRecords", maintenance.count());
        m.put("totalCost", nz(maintenance.totalCost()));
        m.put("thisMonthRecords", maintenance.countByServiceDateBetween(monthStart, monthEnd));
        m.put("thisMonthCost", nz(maintenance.costBetween(monthStart, monthEnd)));
        m.put("byType", byType);
        m.put("recent", maintenance.findTop5ByOrderByServiceDateDescIdDesc());

        Map<String, Object> out = new LinkedHashMap<>();
        out.put("vehicles", v);
        out.put("drivers", Map.of("total", drivers.count()));
        out.put("documents", d);
        out.put("maintenance", m);
        return out;
    }
}
