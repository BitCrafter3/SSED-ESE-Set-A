$ErrorActionPreference = 'Stop'
$namespace = 'bookstore'
kubectl get namespace $namespace *> $null
if ($LASTEXITCODE -ne 0) { throw 'Apply k8s/00-namespace.yaml first.' }
$username = Read-Host 'PostgreSQL username'
$securePassword = Read-Host 'PostgreSQL password' -AsSecureString
$grafanaPasswordSecure = Read-Host 'Grafana admin password' -AsSecureString
$ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
try { $password = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
$grafanaPtr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($grafanaPasswordSecure)
try { $grafanaPassword = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($grafanaPtr) }
finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($grafanaPtr) }
function ToBase64([string]$value) {
  [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($value))
}
$user64 = ToBase64 $username
$password64 = ToBase64 $password
$grafanaPassword64 = ToBase64 $grafanaPassword
$escapedUsername = [Uri]::EscapeDataString($username)
$escapedPassword = [Uri]::EscapeDataString($password)
$databaseUrl64 = ToBase64 "postgresql://${escapedUsername}:${escapedPassword}@postgres:5432/bookstore"
$manifest = @"
apiVersion: v1
kind: Secret
metadata:
  name: bookstore-db
  namespace: bookstore
type: Opaque
data:
  POSTGRES_USER: $user64
  POSTGRES_PASSWORD: $password64
  DATABASE_URL: $databaseUrl64
"@
$manifest | kubectl apply -f -
if ($LASTEXITCODE -ne 0) { throw 'Secret creation failed.' }
$grafanaManifest = @"
apiVersion: v1
kind: Secret
metadata:
  name: grafana-admin
  namespace: bookstore
type: Opaque
data:
  username: YWRtaW4=
  password: $grafanaPassword64
"@
$grafanaManifest | kubectl apply -f -
if ($LASTEXITCODE -ne 0) { throw 'Grafana Secret creation failed.' }
Remove-Variable password, grafanaPassword, securePassword, grafanaPasswordSecure, manifest, grafanaManifest, user64, password64, databaseUrl64, grafanaPassword64, escapedUsername, escapedPassword, username
Write-Host 'PostgreSQL and Grafana Kubernetes Secrets created.'
