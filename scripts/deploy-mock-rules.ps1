# Deploys the DEV rules (mock payment mode). See firestore.rules.mock header.
# Usage:  powershell -File scripts/deploy-mock-rules.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$prod = Join-Path $root 'firestore.rules'
$dev = Join-Path $root 'firestore.rules.mock'

Copy-Item $prod (Join-Path $root 'firestore.rules.prod.bak') -Force
Copy-Item $dev $prod -Force
Write-Host 'Deployed: firestore.rules.mock -> firestore.rules'
Write-Host 'Run:  firebase deploy --only firestore:rules'
Write-Host 'Then restore production rules with scripts/deploy-secure-rules.ps1'