package com.stark.vms.service;

import com.stark.vms.exception.ConflictException;
import com.stark.vms.exception.DuplicateVehicleException;
import com.stark.vms.exception.NotFoundException;
import com.stark.vms.exception.VehicleNotFoundException;
import com.stark.vms.model.*;
import com.stark.vms.repository.*;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Set;

@Service
public class VehicleService {

    private static final Set<String> SORTABLE =
            Set.of("id", "vehicleNumber", "vehicleType", "make", "model", "ownerName", "status");

    private final VehicleRepository repository;
    private final DriverRepository driverRepository;
    private final VehicleDocumentRepository documentRepository;
    private final MaintenanceRecordRepository maintenanceRepository;
    private final FileStorageService storage;

    public VehicleService(VehicleRepository repository,
                          DriverRepository driverRepository,
                          VehicleDocumentRepository documentRepository,
                          MaintenanceRecordRepository maintenanceRepository,
                          FileStorageService storage) {
        this.repository = repository;
        this.driverRepository = driverRepository;
        this.documentRepository = documentRepository;
        this.maintenanceRepository = maintenanceRepository;
        this.storage = storage;
    }

    // ---- search / filter / sort / pagination (all done in the database) ----
    public PageResponse<Vehicle> search(String search, VehicleStatus status, String type,
                                        String sortBy, String direction, int page, int size) {
        String field = SORTABLE.contains(sortBy) ? sortBy : "id";
        Sort sort = "asc".equalsIgnoreCase(direction) ? Sort.by(field).ascending() : Sort.by(field).descending();
        Pageable pageable = PageRequest.of(Math.max(page, 0), Math.min(Math.max(size, 1), 100), sort);
        Page<Vehicle> result = repository.findAll(VehicleSpecs.filter(search, status, type), pageable);
        return new PageResponse<>(result.getContent(), result.getNumber(), result.getSize(),
                result.getTotalElements(), result.getTotalPages());
    }

    public Vehicle getById(Long id) {
        return repository.findById(id).orElseThrow(() -> new VehicleNotFoundException(id));
    }

    public Vehicle create(Vehicle v) {
        v.setId(null);
        v.setDriver(null); // drivers are assigned through the assignment endpoint
        v.setVehicleNumber(normalize(v.getVehicleNumber()));
        if (v.getStatus() == null) v.setStatus(VehicleStatus.ACTIVE);
        if (repository.existsByVehicleNumberIgnoreCase(v.getVehicleNumber())) {
            throw new DuplicateVehicleException(v.getVehicleNumber());
        }
        return repository.save(v);
    }

    public Vehicle update(Long id, Vehicle incoming) {
        Vehicle existing = getById(id);
        String number = normalize(incoming.getVehicleNumber());
        if (repository.existsByVehicleNumberIgnoreCaseAndIdNot(number, id)) {
            throw new DuplicateVehicleException(number);
        }
        existing.setVehicleNumber(number);
        existing.setVehicleType(incoming.getVehicleType());
        existing.setMake(incoming.getMake());
        existing.setModel(incoming.getModel());
        existing.setOwnerName(incoming.getOwnerName());
        if (incoming.getStatus() != null) existing.setStatus(incoming.getStatus());
        return repository.save(existing);
    }

    public Vehicle updateStatus(Long id, VehicleStatus status) {
        Vehicle v = getById(id);
        v.setStatus(status);
        return repository.save(v);
    }

    @Transactional
    public void delete(Long id) {
        if (!repository.existsById(id)) throw new VehicleNotFoundException(id);
        List<VehicleDocument> docs = documentRepository.findByVehicleId(id);
        documentRepository.deleteAll(docs);
        maintenanceRepository.deleteAll(maintenanceRepository.findByVehicleId(id));
        repository.deleteById(id);
        docs.forEach(d -> storage.delete(d.getStoredFileName()));
    }

    // ---- driver assignment ----
    @Transactional
    public Vehicle assignDriver(Long vehicleId, Long driverId) {
        Vehicle v = getById(vehicleId);
        Driver d = driverRepository.findById(driverId)
                .orElseThrow(() -> new NotFoundException("Driver with id " + driverId + " not found"));
        if (repository.existsByDriverIdAndIdNot(driverId, vehicleId)) {
            throw new ConflictException("Driver " + d.getName() + " is already assigned to another vehicle");
        }
        v.setDriver(d);
        return repository.save(v);
    }

    public Vehicle unassignDriver(Long vehicleId) {
        Vehicle v = getById(vehicleId);
        v.setDriver(null);
        return repository.save(v);
    }

    private String normalize(String number) {
        return number == null ? null : number.trim().toUpperCase();
    }
}
