# tigr_serial tests.
#   powershell -ExecutionPolicy Bypass -File tests\run_tests.ps1 [-Daomai PATH] [-Wsl DISTRO]
# Windows: the core vectors (Go golden data) and the Windows adapter checks (read only, no COM port is opened).
# Linux: the same core vectors built for linux-x64 and the pty test, run in WSL (-Wsl, default Debian);
# skipped with a message when WSL is not installed.
param(
    [string]$Daomai = "daomai",
    [string]$Wsl = "Debian"
)
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Split-Path -Parent $here
$out = Join-Path ([IO.Path]::GetTempPath()) "tigr_serial-tests"
New-Item -ItemType Directory -Force $out | Out-Null
$paths = @("--path", $root, "--path", $here)
$failed = $false

foreach ($t in @("test_serial_core", "test_windows_adapter")) {
    $exe = Join-Path $out "$t.exe"
    & $Daomai build (Join-Path $here "$t.tg") -o $exe @paths
    if ($LASTEXITCODE -ne 0) { $failed = $true; continue }
    & $exe $here
    if ($LASTEXITCODE -ne 0) { $failed = $true }
}

$wslOk = $false
try { $null = & wsl.exe -d $Wsl -- true 2>$null; $wslOk = ($LASTEXITCODE -eq 0) } catch { $wslOk = $false }
if (-not $wslOk) {
    Write-Host "SKIP Linux tests: WSL distribution '$Wsl' is not available"
} else {
    $outWsl = (& wsl.exe -d $Wsl -- wslpath -a ($out -replace '\\', '/')).Trim()
    $hereWsl = (& wsl.exe -d $Wsl -- wslpath -a ($here -replace '\\', '/')).Trim()
    foreach ($t in @("test_serial_core", "test_linux_pty")) {
        $exe = Join-Path $out "$t-linux"
        & $Daomai build (Join-Path $here "$t.tg") -o $exe --target linux-x64 @paths
        if ($LASTEXITCODE -ne 0) { $failed = $true; continue }
        & wsl.exe -d $Wsl -- "$outWsl/$t-linux" $hereWsl
        if ($LASTEXITCODE -ne 0) { $failed = $true }
    }
}
if ($failed) { Write-Host "RESULT: FAIL"; exit 1 }
Write-Host "RESULT: PASS"
exit 0