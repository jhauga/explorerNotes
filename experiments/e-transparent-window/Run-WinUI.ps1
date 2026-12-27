# Experiment E, WinUI 3 measurement: builds the probe in winui\ and runs it once. See winui\Program.cs for what it does.
# Run with: powershell -File Run-WinUI.ps1
# The window shows in the bottom-right corner of the primary monitor for about five seconds, then closes.
# Writes result-winui.md and capture-winui.png beside this script. The capture shows what was behind the window, so it
# stays out of git.

$ErrorActionPreference = 'Stop'
$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
$env:DOTNET_NOLOGO = '1'

$project = Join-Path $PSScriptRoot 'winui\TiltProbe.csproj'
dotnet build $project -c Release -v minimal
if ($LASTEXITCODE -ne 0) { throw "Build failed with exit code $LASTEXITCODE" }

$exe = Join-Path $PSScriptRoot 'winui\bin\Release\net11.0-windows10.0.26100.0\win-x64\TiltProbe.exe'
$process = Start-Process -FilePath $exe -ArgumentList "`"$PSScriptRoot`"" -PassThru -Wait
if ($process.ExitCode -ne 0) { throw "The probe exited with code $($process.ExitCode)" }

$bmp = Join-Path $PSScriptRoot 'capture-winui.bmp'
if (Test-Path $bmp) {
    Add-Type -AssemblyName System.Drawing
    $image = [System.Drawing.Image]::FromFile($bmp)
    $image.Save((Join-Path $PSScriptRoot 'capture-winui.png'), [System.Drawing.Imaging.ImageFormat]::Png)
    $image.Dispose()
    Remove-Item $bmp
}

Get-Content (Join-Path $PSScriptRoot 'result-winui.md')
