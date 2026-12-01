package com.stark.vms.service;

import com.stark.vms.exception.NotFoundException;
import com.stark.vms.model.*;
import com.stark.vms.repository.VehicleDocumentRepository;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Set;

@Service
public class DocumentService {

    // these document types must carry an expiry date
    private static final Set<DocumentType> EXPIRY_REQUIRED =
            Set.of(DocumentType.TAX_TOKEN, DocumentType.INSURANCE, DocumentType.FITNESS_CERTIFICATE);

    private final VehicleDocumentRepository repository;
    private final VehicleService vehicleService;
    private final FileStorageService storage;

    public DocumentService(VehicleDocumentRepository repository, VehicleService vehicleService,
                           FileStorageService storage) {
        this.repository = repository;
        this.vehicleService = vehicleService;
        this.storage = storage;
    }

    public List<VehicleDocument> listForVehicle(Long vehicleId) {
        vehicleService.getById(vehicleId);
        return repository.findByVehicleIdOrderByUploadedAtDesc(vehicleId);
    }

    public VehicleDocument get(Long id) {
        return repository.findById(id).orElseThrow(() -> new NotFoundException("Document with id " + id + " not found"));
    }

    public VehicleDocument upload(Long vehicleId, DocumentType type, String number,
                                  LocalDate expiryDate, MultipartFile file) {
        Vehicle vehicle = vehicleService.getById(vehicleId);
        if (EXPIRY_REQUIRED.contains(type) && expiryDate == null) {
            throw new IllegalArgumentException("Expiry date is required for this document type");
        }
        String stored = storage.store(file);

        VehicleDocument d = new VehicleDocument();
        d.setVehicle(vehicle);
        d.setDocumentType(type);
        d.setDocumentNumber(number == null || number.isBlank() ? null : number.trim());
        d.setExpiryDate(expiryDate);
        d.setOriginalFileName(file.getOriginalFilename());
        d.setStoredFileName(stored);
        d.setContentType(storage.contentTypeFor(file.getOriginalFilename()));
        d.setUploadedAt(LocalDateTime.now());
        return repository.save(d);
    }

    public void delete(Long id) {
        VehicleDocument d = get(id);
        repository.delete(d);
        storage.delete(d.getStoredFileName());
    }
}
