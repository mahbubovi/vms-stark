package com.stark.vms.service;

import com.stark.vms.exception.ConflictException;
import com.stark.vms.exception.NotFoundException;
import com.stark.vms.model.Driver;
import com.stark.vms.repository.DriverRepository;
import com.stark.vms.repository.VehicleRepository;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class DriverService {

    private final DriverRepository repository;
    private final VehicleRepository vehicleRepository;

    public DriverService(DriverRepository repository, VehicleRepository vehicleRepository) {
        this.repository = repository;
        this.vehicleRepository = vehicleRepository;
    }

    public List<Driver> list(String search) {
        if (search == null || search.isBlank()) return repository.findAll(Sort.by("name"));
        return repository.search(search.trim());
    }

    public List<Driver> available() {
        return repository.findUnassigned();
    }

    public Driver getById(Long id) {
        return repository.findById(id).orElseThrow(() -> new NotFoundException("Driver with id " + id + " not found"));
    }

    public Driver create(Driver d) {
        d.setId(null);
        d.setLicenseNumber(d.getLicenseNumber().trim().toUpperCase());
        if (repository.existsByLicenseNumberIgnoreCase(d.getLicenseNumber())) {
            throw new ConflictException("A driver with license number '" + d.getLicenseNumber() + "' already exists");
        }
        return repository.save(d);
    }

    public Driver update(Long id, Driver in) {
        Driver d = getById(id);
        String license = in.getLicenseNumber().trim().toUpperCase();
        if (repository.existsByLicenseNumberIgnoreCaseAndIdNot(license, id)) {
            throw new ConflictException("A driver with license number '" + license + "' already exists");
        }
        d.setName(in.getName());
        d.setLicenseNumber(license);
        d.setPhone(in.getPhone());
        d.setEmail(in.getEmail());
        d.setLicenseExpiryDate(in.getLicenseExpiryDate());
        return repository.save(d);
    }

    public void delete(Long id) {
        Driver d = getById(id);
        vehicleRepository.findFirstByDriverId(id).ifPresent(v -> {
            throw new ConflictException("Driver is assigned to vehicle " + v.getVehicleNumber() + ". Unassign first.");
        });
        repository.delete(d);
    }
}
