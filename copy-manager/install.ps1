# ==================================================================
#  SAMUSIGNAL AI - VPS COPY MANAGER  INSTALL (ek baar)
#  VPS pe PowerShell kholo aur ye ek line chalao:
#
#  [Net.ServicePointManager]::SecurityProtocol='Tls12';iex(iwr https://raw.githubusercontent.com/ankushchhajed7-cmd/samusignal/main/copy-manager/install.ps1 -UseBasicParsing).Content
#
#  Pehle se: VPS pe MetaTrader 5 install ho aur ek baar khol ke band
#  kiya ho (taaki MQL5 folder ban jaaye). Aapke 10 / 11 wale MT5 ko ye
#  kabhi nahi chhoota.
#
#  Kya karta hai:
#   1. C:\SamuCopy2 me Node.js (portable, admin nahi chahiye) + manager.mjs + rules.mjs
#   2. config.json Notepad me (FirebaseAuth daalo; SamuScanner pehle se ho to wahan se khud le leta hai)
#   3. Task Scheduler me "SamuCopyManager" (har 1 min jaanch, chhupa) - manager hamesha chalu rahe
#   4. Ek baar chala ke VPS ki "password-chaabi" ki pehchaan dikhata hai -> app me milao
#  Hatana ho to:  Unregister-ScheduledTask -TaskName SamuCopyManager -Confirm:$false
# ==================================================================
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ErrorActionPreference = 'Stop'
$Base = 'C:\SamuCopy2'
$Raw  = 'https://raw.githubusercontent.com/ankushchhajed7-cmd/samusignal/main/copy-manager/'
$NodeVer = 'v22.11.0'
$NodeDir = Join-Path $Base 'node'
$Node = Join-Path $NodeDir 'node.exe'

Write-Host ''
Write-Host '=== SAMUSIGNAL AI - Copy Manager install ===' -ForegroundColor Yellow
New-Item -ItemType Directory -Path $Base -Force | Out-Null

$scanNode = 'C:\SamuScanner\node\node.exe'
if (-not (Test-Path $Node)) {
    if (Test-Path $scanNode) {
        Write-Host '1/5  Node.js SamuScanner se copy...'
        Copy-Item 'C:\SamuScanner\node' $NodeDir -Recurse -Force
    } else {
        Write-Host "1/5  Node.js $NodeVer download ho raha hai (~30 MB)..."
        $zip = Join-Path $env:TEMP 'samucopy-node.zip'
        Invoke-WebRequest -Uri "https://nodejs.org/dist/$NodeVer/node-$NodeVer-win-x64.zip" -OutFile $zip -UseBasicParsing
        $tmp = Join-Path $env:TEMP 'samucopy-node'
        if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
        Expand-Archive -Path $zip -DestinationPath $tmp -Force
        Move-Item (Join-Path $tmp "node-$NodeVer-win-x64") $NodeDir
        Remove-Item $zip -Force
    }
} else { Write-Host '1/5  Node.js pehle se hai.' }

Write-Host '2/5  manager download...'
foreach ($f in @('rules.mjs', 'manager.mjs', 'winshow.ps1')) {
    Invoke-WebRequest -Uri ($Raw + $f) -OutFile (Join-Path $Base $f) -UseBasicParsing
}

$cfg = Join-Path $Base 'config.json'
if (-not (Test-Path $cfg)) {
    $auth = 'YAHAN_FIREBASE_AUTH'
    try { $sc = Get-Content 'C:\SamuScanner\config.json' -Raw | ConvertFrom-Json; if ($sc.fbAuth -and $sc.fbAuth -notmatch 'YAHAN') { $auth = $sc.fbAuth } } catch {}
    $tpl = @"
{
  "fbUrl": "https://forexdiagnosis-default-rtdb.asia-southeast1.firebasedatabase.app",
  "fbAuth": "$auth",
  "mt5Path": "",
  "branch": "main"
}
"@
    Set-Content -Path $cfg -Value ($tpl -replace "`r?`n", "`r`n") -Encoding ASCII
}
Write-Host '3/5  config.json Notepad me khul rahi hai:' -ForegroundColor Cyan
Write-Host '     fbAuth   -> News Pusher / Data Feed EA wala FirebaseAuth (bhara ho to bas band karo)'
Write-Host '     mt5Path  -> khaali chhodo (khud dhoondhta hai). Broker ka MT5 chahiye to uska folder, jaise C:\\Program Files\\Exness MT5'
Write-Host '     Save (Ctrl+S) karke Notepad BAND karo.'
Start-Process notepad.exe -ArgumentList $cfg -Wait

$vbs = 'CreateObject("WScript.Shell").Run """' + $Node + '"" ""' + (Join-Path $Base 'manager.mjs') + '""", 0, False'
Set-Content -Path (Join-Path $Base 'run.vbs') -Value $vbs -Encoding ASCII

Write-Host '4/5  Task Scheduler (login par + har 1 min jaanch; manager pehle se chalu ho to kuch nahi)...'
$act = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument ('"' + (Join-Path $Base 'run.vbs') + '"') -WorkingDirectory $Base
$t1  = New-ScheduledTaskTrigger -AtLogOn
$t2  = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddMinutes(1)) -RepetitionInterval (New-TimeSpan -Minutes 1) -RepetitionDuration (New-TimeSpan -Days 3650)
$usr = $env:USERNAME
if ($env:USERDOMAIN) { $usr = $env:USERDOMAIN + '\' + $env:USERNAME }
$pr  = New-ScheduledTaskPrincipal -UserId $usr -LogonType Interactive -RunLevel Limited
$set = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -StartWhenAvailable
Register-ScheduledTask -TaskName 'SamuCopyManager' -Action $act -Trigger @($t1, $t2) -Principal $pr -Settings $set -Force | Out-Null

Write-Host '5/5  Manager chalu ho raha hai...'
Start-Process wscript.exe -ArgumentList ('"' + (Join-Path $Base 'run.vbs') + '"')
Start-Sleep -Seconds 8
Write-Host ''
Get-Content (Join-Path $Base 'manager.log') -Tail 6 -ErrorAction SilentlyContinue
Write-Host ''
Write-Host 'HO GAYA.' -ForegroundColor Green
Write-Host 'Upar "chaabi XXXX-XXXX-XXXX-XXXX" dikhegi. SAMUSIGNAL AI -> 🔁 COPY -> VPS me wahi dikhe to "यही मेरा VPS" dabao.'
Write-Host 'Log: C:\SamuCopy2\manager.log'
Write-Host 'Zaroori: VPS ka Windows login band (sign out) mat karo - Disconnect karo. MT5 tabhi chalte hain.'
