# Stark Group VMS (Assignments 1 + 2)

Flutter Web + Spring Boot + MySQL + REST API.

## Run
1. Start MySQL; set username/password in `backend/src/main/resources/application.properties`.
   Tables are created/updated automatically.
2. Backend:   `cd backend && mvn spring-boot:run`   (http://localhost:8080)
3. Frontend:  `cd frontend && flutter create . --platforms web && flutter pub get && flutter run -d chrome`

Uploaded documents are saved in `backend/uploads/` (metadata + expiry in MySQL).

## Assignment 2 feature map
| # | Feature | Backend | Frontend |
|---|---|---|---|
| 1 | Document upload | POST /api/vehicles/{id}/documents (multipart) | Vehicle > Documents tab |
| 2 | Expiry tracking | computed `expiryStatus`: EXPIRED / EXPIRING_SOON (30 days) / VALID | colored chips |
| 3 | Maintenance records | POST/PUT/DELETE /api/vehicles/{id}/maintenance, /api/maintenance/{id} | Vehicle > Maintenance tab |
| 4 | Maintenance history | GET /api/vehicles/{id}/maintenance (newest first) | Maintenance tab |
| 5 | Vehicle status | `status` field + PATCH /api/vehicles/{id}/status | form + Overview tab |
| 6 | Search | GET /api/vehicles?search= (number, make, model, owner, driver) | search box |
| 7 | Filter/sort/pagination | ?status=&type=&sortBy=&direction=&page=&size= (DB-side) | filters + pager |
| 8 | Driver CRUD | /api/drivers (unique license number) | Drivers page |
| 9 | Assignment | PUT /api/vehicles/{id}/driver/{driverId}, DELETE /api/vehicles/{id}/driver | Overview tab |
| 10 | Dashboard | GET /api/dashboard | Dashboard page |

## Rules enforced
- Vehicle number and driver license number are unique (409 on duplicates)
- One driver can be assigned to only one vehicle at a time (409)
- A driver assigned to a vehicle cannot be deleted until unassigned
- Tax token, insurance and fitness documents require an expiry date
- Only PDF/JPG/PNG up to 10MB
- Deleting a vehicle also deletes its documents (and files) and maintenance records

## Deployment
- Frontend (Flutter Web) -> Vercel: `cd frontend; .\deploy-vercel.ps1 -ApiUrl "https://<backend>/api"`
- Backend (Spring Boot) -> Render/Railway using `backend/Dockerfile`
- Backend env vars: `DB_URL` (jdbc:mysql://...), `DB_USER`, `DB_PASSWORD`
- Note: uploaded files live on the backend's disk; free hosts wipe it on redeploy.
