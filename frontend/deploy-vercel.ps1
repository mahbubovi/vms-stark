# Usage (PowerShell, inside the frontend folder):
#   .\deploy-vercel.ps1 -ApiUrl "https://your-backend.onrender.com/api"
param([Parameter(Mandatory = $true)][string]$ApiUrl)

flutter build web --release --dart-define=API_URL=$ApiUrl
Copy-Item vercel.json build/web/vercel.json -Force
Set-Location build/web
vercel --prod
Set-Location ../..
