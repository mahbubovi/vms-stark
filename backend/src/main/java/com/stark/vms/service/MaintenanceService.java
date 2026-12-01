package com.stark.vms.service;

import com.stark.vms.exception.NotFoundException;
import com.stark.vms.model.MaintenanceRecord;
import com.stark.vms.repository.MaintenanceRecordRepository;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class MaintenanceService {

    private final MaintenanceRecordRepository repository;
    private final VehicleService vehicleService;

    public MaintenanceService(MaintenanceRecordRepository repository, VehicleService vehicleService) {
        this.repository = repository;
        this.vehicleService = vehicleService;
    }

    public List<MaintenanceRecord> history(Long vehicleId) {
        vehicleService.getById(vehicleId);
        return repository.findByVehicleIdOrderByServiceDateDescIdDesc(vehicleId);
    }

    public MaintenanceRecord add(Long vehicleId, MaintenanceRecord r) {
        r.setId(null);
        r.setVehicle(vehicleService.getById(vehicleId));
        return repository.save(r);
    }

    public MaintenanceRecord update(Long id, MaintenanceRecord in) {
        MaintenanceRecord r = repository.findById(id)
                .orElseThrow(() -> new NotFoundException("Maintenance record with id " + id + " not found"));
        r.setServiceDate(in.getServiceDate());
        r.setMaintenanceType(in.getMaintenanceType());
        r.setCost(in.getCost());
        r.setVendor(in.getVendor());
        r.setNotes(in.getNotes());
        return repository.save(r);
    }

    public void delete(Long id) {
        if (!repository.existsById(id)) throw new NotFoundException("Maintenance record with id " + id + " not found");
        repository.deleteById(id);
    }
}
