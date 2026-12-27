# Runs one check inside Windows Sandbox. The Sandbox's logon command starts it, as written by Start-SandboxCheck.ps1:
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\Checks\Run-Inside.ps1 -Check <name> -Times <n>
# Records who the checks run as, runs C:\Checks\<name>.ps1, which repeats each scenario $Times times, writes done.flag
# to C:\Results, and shuts the Sandbox down, which closes its window on the host.

param([Parameter(Mandatory = $true)][string]$Check, [int]$Times = 10)

. (Join-Path $PSScriptRoot 'Common.ps1')
Start-Transcript -Path (Join-Path $Results 'inside-transcript.txt') | Out-Null
try {
    $identity = [System.Security.Principal.WindowsIdentity]::GetCurrent()
    $administrator = ([System.Security.Principal.WindowsPrincipal]$identity).IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator)
    $level = switch -Regex ((whoami /groups) -join "`n") { 'S-1-16-16384' { 'system'; break } 'S-1-16-12288' { 'high, elevated'; break } 'S-1-16-8192' { 'medium, not elevated'; break } default { 'unknown' } }
    Add-Result 'Sandbox' 'Who the checks run as' $null "account $($identity.Name.Split('\')[-1]); member of Administrators: $administrator; integrity level: $level; Windows $([Environment]::OSVersion.Version); PowerShell $($PSVersionTable.PSVersion)"
    & (Join-Path $PSScriptRoot "$Check.ps1")
}
catch {
    Add-Result 'Sandbox' 'The check ran to its end' $false ($_ | Out-String)
}
finally {
    Stop-Transcript | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $Results 'done.flag'), (Get-Date -Format o), $utf8)
    shutdown.exe /s /t 5
}
