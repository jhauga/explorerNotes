# Builds Explorer Note from this folder's source and installs it for the current user.
#   powershell -NoProfile -ExecutionPolicy Bypass -File install.ps1 [-Quiet]
[CmdletBinding()]
param(
    # Installs without the app's message boxes.
    [switch]$Quiet
)
$ErrorActionPreference = 'Stop'

function Stop-Install([string]$Reason) {
    [Console]::Error.WriteLine($Reason)
    exit 1
}

# ----- What this computer runs -----
if ([Environment]::OSVersion.Platform -ne 'Win32NT') {
    Stop-Install 'Explorer Note runs only on Windows 11, version 22H2 or newer. There is no macOS or Linux version.'
}
$build = [Environment]::OSVersion.Version.Build
if ($build -lt 22621) {
    Stop-Install "Explorer Note needs Windows 11, version 22H2 (build 22621) or newer. This computer has build $build."
}
$policy = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' -ErrorAction SilentlyContinue
if ($policy.VerifiedAndReputablePolicyState -eq 1) {
    Stop-Install 'Smart App Control is on. Explorer Note is not signed, so Windows would refuse to start it.'
}

# ----- What building needs -----
$sdk = (Get-Content (Join-Path $PSScriptRoot 'global.json') -Raw | ConvertFrom-Json).sdk.version
if (-not (Get-Command dotnet -ErrorAction SilentlyContinue) -or -not (@(dotnet --list-sdks) -like "$sdk *")) {
    Stop-Install "Building Explorer Note needs the .NET SDK, version $sdk exactly, from https://dotnet.microsoft.com/download"
}

# ----- Build -----
$appFolder = Join-Path $PSScriptRoot 'artifacts\ExplorerNote'
# dotnet looks for global.json from the current folder, not the project's.
Push-Location $PSScriptRoot
try {
    # win-x64 on ARM64 computers too: Windows 11 runs it there.
    dotnet publish 'src\ExplorerNote.App\ExplorerNote.App.csproj' -c Release -r win-x64 --self-contained true -o $appFolder
    if ($LASTEXITCODE -ne 0) {
        Stop-Install 'The build failed; see the messages above. Nothing was installed.'
    }
}
finally {
    Pop-Location
}

# ----- Install -----
$arguments = @('--install')
if ($Quiet) { $arguments += '--quiet' }
# Not Start-Process -Wait, which would also wait for the background app that --install starts.
$install = Start-Process (Join-Path $appFolder 'ExplorerNote.exe') -ArgumentList $arguments -PassThru
# Windows PowerShell loses the exit code unless the handle was read while the process ran.
$null = $install.Handle
$install.WaitForExit()
if ($install.ExitCode -ne 0) {
    Stop-Install "Installing failed with exit code $($install.ExitCode)."
}
Write-Host "Explorer Note is installed in $env:LOCALAPPDATA\Programs\ExplorerNote."
