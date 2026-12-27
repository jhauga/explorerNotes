# Opens a sticky note on a scratch note, for trying by hand what Run-WindowChecks.ps1 cannot: real keys, clicks and
# drags. The list of what to try is at the end of result.md.
# Run with: powershell -NoProfile -ExecutionPolicy Bypass -File Open-TestNote.ps1
# The note is scratch\manual\#Try me.xnote beside this script. Run-WindowChecks.ps1 removes the scratch folder.

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$exe = Join-Path $repo 'src\ExplorerNote.App\bin\Debug\net11.0-windows10.0.26100.0\win-x64\ExplorerNote.exe'
if (-not (Test-Path $exe)) { throw "Build ExplorerNote.slnx first: $exe is missing" }

$folder = Join-Path $PSScriptRoot 'scratch\manual'
New-Item -ItemType Directory $folder -Force | Out-Null
$note = Join-Path $folder '#Try me.xnote'
if (-not (Test-Path $note)) {
    [System.IO.File]::WriteAllText($note, "Milk`r`nEggs", (New-Object System.Text.UTF8Encoding $false))
}

# Started through the shell, so the note does not keep this script's output open while it runs.
Start-Process -FilePath $exe -ArgumentList ('"' + $note + '"')
"Opened $note"
