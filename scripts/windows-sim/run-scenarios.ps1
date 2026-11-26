<#
Windows attack SIMULATIONS for the lab (Phase 5). LAB USE ONLY.

Each test reproduces the *footprint* of a common attacker technique using
harmless commands, so Sysmon and Windows logging produce the same events a real
attack would, and Wazuh can be checked for detection. Nothing here steals data,
dumps credentials, or persists after the script ends: every change is undone.

Run on WIN11-CLIENT in an elevated PowerShell window:
    powershell -ExecutionPolicy Bypass -File <CD drive>:\windows-sim\run-scenarios.ps1

Scenarios (numbers match attack-scenarios/README.md):
  2  T1059.001  Encoded PowerShell command      (runs Write-Output, nothing else)
  3  T1053.005  Scheduled task created + removed (task only echoes text)
  6  T1087      Domain account and group discovery (read-only queries)
  9  T1136.001  Local account created, added to Administrators, then deleted
 10  T1070.001  Application event log cleared (run last; skip with -SkipLogClear)

Not included: scenario 4 (credential dumping). Simulating it safely needs a
purpose-built test tool, so it is left out on purpose.
#>
param(
    [switch]$SkipLogClear,
    # Run only some scenarios, for example: -Only 3,10
    # Taken as text and split here: with "powershell -File", an [int[]] parameter
    # turns "3,10" into the single number 310.
    [string]$Only = ''
)
$OnlyList = @($Only -split '[,\s]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ })
function Want($n) { $OnlyList.Count -eq 0 -or $OnlyList -contains $n }
if ($Only -and $OnlyList.Count -eq 0) { Write-Host "Could not read -Only '$Only'. Use for example: -Only 3,10" -ForegroundColor Red; exit 1 }

$ErrorActionPreference = 'Continue'
$results = [System.Collections.Generic.List[object]]::new()
function Step($id, $technique, $name, [scriptblock]$body) {
    if (-not (Want $id)) { return }
    $start = (Get-Date).ToUniversalTime()
    Write-Host ""
    Write-Host ("=== Scenario {0} | {1} | {2} ===" -f $id, $technique, $name) -ForegroundColor Cyan
    try { & $body; $ok = 'ran' } catch { Write-Host $_.Exception.Message -ForegroundColor Yellow; $ok = 'error' }
    $results.Add([pscustomobject]@{ Scenario = $id; Technique = $technique; Name = $name
        StartUTC = $start.ToString('yyyy-MM-dd HH:mm:ss'); Result = $ok })
    Start-Sleep -Seconds 5   # spacing makes each scenario easy to find in Wazuh
}

$id = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Run this from an elevated (Run as administrator) PowerShell window." -ForegroundColor Red
    exit 1
}
Write-Host "Lab attack simulations starting on $env:COMPUTERNAME as $($id.Name)" -ForegroundColor Green

Step 2 'T1059.001' 'Encoded PowerShell command' {
    $cmd = "Write-Output 'LABSIM T1059.001 encoded command test'"
    $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cmd))
    powershell.exe -NoProfile -NonInteractive -EncodedCommand $enc
}

Step 3 'T1053.005' 'Scheduled task created and removed' {
    schtasks.exe /Create /TN 'LabSim-T1053' /TR 'cmd.exe /c echo LABSIM' /SC ONCE /ST 23:59 /F
    Start-Sleep -Seconds 3
    schtasks.exe /Delete /TN 'LabSim-T1053' /F
}

Step 6 'T1087' 'Domain account and group discovery' {
    net.exe user /domain
    net.exe group "Domain Admins" /domain
    net.exe localgroup Administrators
    if ($env:USERDNSDOMAIN) { nltest.exe /dclist:$env:USERDNSDOMAIN }
}

Step 9 'T1136.001' 'Local admin account created then deleted' {
    $name = 'labsim-admin'
    # Random throwaway password: never shown, and the account is deleted below.
    # 14 characters: longer passwords make "net user" stop and ask a Y/N question.
    $pw = -join ((48..57 + 65..90 + 97..122) | Get-Random -Count 11 | ForEach-Object { [char]$_ }) + '!a1'
    net.exe user $name $pw /add /comment:"LABSIM T1136 test account"
    net.exe localgroup Administrators $name /add
    Start-Sleep -Seconds 3
    net.exe localgroup Administrators $name /delete
    net.exe user $name /delete
    $pw = $null
}

if (-not $SkipLogClear) {
    Step 10 'T1070.001' 'Application event log cleared' {
        wevtutil.exe cl Application
    }
}

Write-Host ""
Write-Host "=== Summary (times in UTC, use them to find the events in Wazuh) ===" -ForegroundColor Green
$results | Format-Table -AutoSize
$log = Join-Path $env:PUBLIC ("labsim-run-{0}.csv" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
$results | Export-Csv -NoTypeInformation -Path $log
Write-Host "Saved to $log"
