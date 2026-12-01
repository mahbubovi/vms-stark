package com.stark.vms.controller;

import com.stark.vms.model.PageResponse;
import com.stark.vms.model.Vehicle;
import com.stark.vms.model.VehicleStatus;
import com.stark.vms.service.VehicleService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/vehicles")
public class VehicleController {

    private final VehicleService service;

    public VehicleController(VehicleService service) {
        this.service = service;
    }

    @GetMapping
    public PageResponse<Vehicle> list(@RequestParam(required = false) String search,
                                      @RequestParam(required = false) VehicleStatus status,
                                      @RequestParam(required = false) String type,
                                      @RequestParam(defaultValue = "id") String sortBy,
                                      @RequestParam(defaultValue = "desc") String direction,
                                      @RequestParam(defaultValue = "0") int page,
                                      @RequestParam(defaultValue = "10") int size) {
        return service.search(search, status, type, sortBy, direction, page, size);
    }

    @GetMapping("/{id}")
    public Vehicle get(@PathVariable Long id) {
        return service.getById(id);
    }

    @PostMapping
    public ResponseEntity<Vehicle> create(@Valid @RequestBody Vehicle vehicle) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.create(vehicle));
    }

    @PutMapping("/{id}")
    public Vehicle update(@PathVariable Long id, @Valid @RequestBody Vehicle vehicle) {
        return service.update(id, vehicle);
    }

    @PatchMapping("/{id}/status")
    public Vehicle updateStatus(@PathVariable Long id, @RequestBody Map<String, String> body) {
        String status = body.get("status");
        if (status == null) throw new IllegalArgumentException("status is required");
        return service.updateStatus(id, VehicleStatus.valueOf(status.trim().toUpperCase()));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) {
        service.delete(id);
        return ResponseEntity.noContent().build();
    }

    // ---- driver assignment ----
    @PutMapping("/{id}/driver/{driverId}")
    public Vehicle assignDriver(@PathVariable Long id, @PathVariable Long driverId) {
        return service.assignDriver(id, driverId);
    }

    @DeleteMapping("/{id}/driver")
    public Vehicle unassignDriver(@PathVariable Long id) {
        return service.unassignDriver(id);
    }
}
