package com.stark.vms.controller;

import com.stark.vms.model.MaintenanceRecord;
import com.stark.vms.service.MaintenanceService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
public class MaintenanceController {

    private final MaintenanceService service;

    public MaintenanceController(MaintenanceService service) {
        this.service = service;
    }

    @GetMapping("/api/vehicles/{vehicleId}/maintenance")
    public List<MaintenanceRecord> history(@PathVariable Long vehicleId) {
        return service.history(vehicleId);
    }

    @PostMapping("/api/vehicles/{vehicleId}/maintenance")
    public ResponseEntity<MaintenanceRecord> add(@PathVariable Long vehicleId,
                                                 @Valid @RequestBody MaintenanceRecord record) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.add(vehicleId, record));
    }

    @PutMapping("/api/maintenance/{id}")
    public MaintenanceRecord update(@PathVariable Long id, @Valid @RequestBody MaintenanceRecord record) {
        return service.update(id, record);
    }

    @DeleteMapping("/api/maintenance/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) {
        service.delete(id);
        return ResponseEntity.noContent().build();
    }
}
