package com.stark.vms.controller;

import com.stark.vms.model.DocumentType;
import com.stark.vms.model.VehicleDocument;
import com.stark.vms.service.DocumentService;
import com.stark.vms.service.FileStorageService;
import org.springframework.core.io.Resource;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.time.LocalDate;
import java.util.List;

@RestController
public class DocumentController {

    private final DocumentService service;
    private final FileStorageService storage;

    public DocumentController(DocumentService service, FileStorageService storage) {
        this.service = service;
        this.storage = storage;
    }

    @GetMapping("/api/vehicles/{vehicleId}/documents")
    public List<VehicleDocument> list(@PathVariable Long vehicleId) {
        return service.listForVehicle(vehicleId);
    }

    @PostMapping(path = "/api/vehicles/{vehicleId}/documents", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<VehicleDocument> upload(
            @PathVariable Long vehicleId,
            @RequestParam("documentType") DocumentType documentType,
            @RequestParam(value = "documentNumber", required = false) String documentNumber,
            @RequestParam(value = "expiryDate", required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate expiryDate,
            @RequestParam("file") MultipartFile file) {
        VehicleDocument saved = service.upload(vehicleId, documentType, documentNumber, expiryDate, file);
        return ResponseEntity.status(HttpStatus.CREATED).body(saved);
    }

    @GetMapping("/api/documents/{id}/file")
    public ResponseEntity<Resource> download(@PathVariable Long id) {
        VehicleDocument d = service.get(id);
        Resource resource = storage.load(d.getStoredFileName());
        MediaType type = d.getContentType() == null
                ? MediaType.APPLICATION_OCTET_STREAM : MediaType.parseMediaType(d.getContentType());
        return ResponseEntity.ok()
                .contentType(type)
                .header(HttpHeaders.CONTENT_DISPOSITION, "inline; filename=\"" + d.getOriginalFileName() + "\"")
                .body(resource);
    }

    @DeleteMapping("/api/documents/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) {
        service.delete(id);
        return ResponseEntity.noContent().build();
    }
}
