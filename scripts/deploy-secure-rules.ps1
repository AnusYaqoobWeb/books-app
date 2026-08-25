# Restores the PRODUCTION (secure) Firestore rules.
# Usage:  powershell -File scripts/deploy-secure-rules.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$prod = Join-Path $root 'firestore.rules'
$bak = Join-Path $root 'firestore.rules.prod.bak'

if (Test-Path $bak) {
  Copy-Item $bak $prod -Force
  Remove-Item $bak -Force
  Write-Host 'Restored production rules:'
  Write-Host '  firebase deploy --only firestore:rules'
} else {
  Write-Host 'No backup found; firestore.rules is already the production file.'
}