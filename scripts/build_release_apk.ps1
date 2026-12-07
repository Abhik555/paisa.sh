<#
.SYNOPSIS
  Builds Paisa.sh's release APK and signs it with Android APK Signature Scheme
  v2/v3 + v3.2 Hybrid Post-Quantum (EC secp384r1 + NIST FIPS 204 ML-DSA-87).

.DESCRIPTION
  Reads credentials from android/key.properties (gitignored). Requires Android
  SDK Build-Tools 37.0.0+ and JDK 24+ (for ML-DSA key support). Zero third-party
  or Google Play dependencies are used.
#>

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $repoRoot
try {
  $propsPath = Join-Path $repoRoot "android\key.properties"
  if (-not (Test-Path $propsPath)) {
    throw "Missing android/key.properties. Generate keys before building."
  }

  $props = @{}
  foreach ($line in Get-Content $propsPath) {
    if ($line -match "^\s*([^#=]+?)\s*=\s*(.+?)\s*$") {
      $props[$matches[1]] = $matches[2]
    }
  }

  $storePass = $props["storePassword"]
  $keyPass = $props["keyPassword"]
  $classicalAlias = $props["keyAlias"]
  $pqcAlias = $props["pqcKeyAlias"]
  $hybridKs = Join-Path $repoRoot "android\app\$($props['storeFile'])"
  $rootKs = Join-Path $repoRoot "android\app\vetra-release.jks"
  $linClass = Join-Path $repoRoot "android\app\vetra-classical.lineage"
  $linPqc = Join-Path $repoRoot "android\app\vetra-pqc.lineage"

  $sdkRoot = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { "$env:LOCALAPPDATA\Android\Sdk" }
  $apksigner = Join-Path $sdkRoot "build-tools\37.0.0\apksigner.bat"
  if (-not (Test-Path $apksigner)) {
    throw "Android SDK Build-Tools 37.0.0 apksigner not found at $apksigner"
  }

  Write-Host "==> Building Flutter release APK..."
  flutter build apk --release
  if ($LASTEXITCODE -ne 0) { throw "flutter build apk --release failed" }

  $apk = Join-Path $repoRoot "build\app\outputs\flutter-apk\app-release.apk"

  if ((Test-Path $hybridKs) -and (Test-Path $linClass) -and (Test-Path $linPqc) -and $pqcAlias) {
    Write-Host "==> Signing with APK Signature Scheme v2/v3 + v3.2 Hybrid PQC (EC secp384r1 + ML-DSA-87)..."
    $rootPass = $props["rootStorePassword"]
    $rootAlias = if ($props["rootKeyAlias"]) { $props["rootKeyAlias"] } else { "vetra" }
    if (-not $rootPass) {
      throw "Missing rootStorePassword in android/key.properties."
    }

    & $apksigner sign `
      --v1-signing-enabled false `
      --v2-signing-enabled true `
      --v3-signing-enabled true `
      --v4-signing-enabled false `
      --hybrid-min-sdk-version 37 `
      --ks $rootKs --ks-key-alias $rootAlias --ks-pass "pass:$rootPass" --key-pass "pass:$rootPass" `
      --next-signer `
      --ks $hybridKs --ks-key-alias $classicalAlias --ks-pass "pass:$storePass" --key-pass "pass:$keyPass" --hybrid-signer-role classical --signer-lineage $linClass `
      --next-signer `
      --ks $hybridKs --ks-key-alias $pqcAlias --ks-pass "pass:$storePass" --key-pass "pass:$keyPass" --hybrid-signer-role pqc --signer-lineage $linPqc `
      $apk
    if ($LASTEXITCODE -ne 0) { throw "apksigner hybrid sign failed" }
  }

  Write-Host "==> Verifying APK signatures..."
  & $apksigner verify -v --print-certs $apk
  if ($LASTEXITCODE -ne 0) { throw "apksigner verify failed" }
} finally {
  Pop-Location
}
