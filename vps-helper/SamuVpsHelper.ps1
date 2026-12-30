# ==================================================================
#  SamuSignal VPS Helper v1.21  -  Ankush New Vision
# ------------------------------------------------------------------
#  KAAM (har 2 min, Task Scheduler se, chhupa hua):
#   1. GitHub (main branch) pe naya commit? -> copytrade-ea ki .mq5
#      files VPS ke har MT5 terminal ke MQL5\Experts me daalta hai.
#   2. Har terminal ki MetaEditor se compile karta hai, errors padhta hai.
#      .ex5 (bina source wale EA) seedha copy hote hain - compile nahi.
#   3. Report (compile result, terminal ka login, Experts log ki aakhri
#      lines, VPS ki RAM) likhta hai:
#        <Common>\Files\SamuCopy\vps.json
#      Bridge EA (v1.02+) ise app tak bhejta hai -> COPY tab "VPS Helper".
#   4. Khud ka naya version bhi GitHub se le leta hai.
#   5. v1.11: SAFAI - repo ki vps-cmd/cleanup.json me naya "id" aaye to
#      MetaEditor / Firefox / faltu PowerShell / faltu Node band, memory
#      ka haal INVESTOR-ID data/_vps/cleanup.json me. MT5 KABHI band nahi.
#
#  Ye kabhi trade NAHI karta, chart pe EA NAHI lagata/hatata, MT5
#  restart NAHI karta. Naya EA chart pe lagana aapka kaam hai.
#
#  Hatana ho to PowerShell me:
#    Unregister-ScheduledTask -TaskName SamuVpsHelper -Confirm:$false
#
#  CHANGELOG
#   v1.21 (30-Dec-2026) MT5 LOG SE TRADE LINES (user: "aaj jo BTC ka recovery ka trade laga tha usme DD kitne gaya tha?"):
#                       repo vps-cmd/logs.json {id, date, match, from, to, journal, experts, max}:
#                       har MT5 ke Journal (logs\<date>.log) + EA log (MQL5\Logs\<date>.log) se
#                       sirf match + samay wali lines (account number chhupa) -> INVESTOR-ID
#                       data/_vps/logs.json. Sirf padhta hai.
#   v1.20 (30-Dec-2026) EK BAAR KA RESTART (user: "aap hi wahan se restart karke de sakte hain to dekhna"):
#                       repo vps-cmd/restart.json {id, mode "restart"} naya id = sirf ek baar
#                       (id restart se pehle state me). Chalu MT5 (terminal64) ke path yaad,
#                       phir shutdown /r /f /t 20. Boot ke baad (user RDP login par Helper
#                       chalta hai) wahi MT5 dobara kholta hai. Nateeja INVESTOR-ID
#                       data/_vps/restart.json (stage restarting / back / failed).
#   v1.19 (30-Dec-2026) SAFAI REPORT me MT5 KHIDKI (user: "icon pe click ke baad koi bhi open nahi ho raha"):
#                       win: Helper / explorer ka session, har chalu MT5 ka session, khidki
#                       hai ya nahi, dikh rahi / minimize, jagah (rect), jawab de raha, title
#                       (lambe ank chhupe), kaun se MT5 band hain. Sirf padhta hai.
#   v1.18 (30-Dec-2026) SAFAI REPORT me REMOTE DESKTOP + IPBAN (user: "abhi bhi nahi khula"):
#                       rdp: TermService haal, port, sun raha / judne wale, RDP allowed,
#                       session ginti (Active / Disc ...), IPBan firewall rule + block IP
#                       ginti, IPBan service + log ki aakhri ban / fail lines (IP sirf
#                       pehle 2 hisse). Sirf padhta hai - unban / firewall badlaav nahi.
#   v1.17 (30-Dec-2026) SAFAI REPORT me CPU + ATKE PROGRAM (user: "abhi bhi working nahi, koi bhi open nahi ho raha"):
#                       cpuTop (3 sec namoona, process ka CPU % + MB), cores, notResponding
#                       (khidki wale program jo jawab nahi de rahe), commitPct (RAM + pagefile),
#                       diskQueue. Kuch band nahi karta.
#   v1.16 (30-Dec-2026) SAFAI me STRATEGY TESTER (user: "ram badha diya, phir bhi hang"):
#                       30 Dec report me sabse bhaari metatester64.exe (~953 MB, MT5 Strategy
#                       Tester agent). Report me ab: testers (MB, kisne chalaya, kitne ghante),
#                       Tester folder GB. cleanup.json "tester": true ho tabhi metatester band
#                       (default false - chalta backtest na ruke). Salah me RAM asli GB.
#   v1.15 (30-Dec-2026) S7 CYCLE RECORD GITHUB PAR (user: "हर साइकिल का मुझे ड्रॉडाउन का रिकॉर्ड चाहिए"):
#                       PERSONAL FX v11.35 har S7 cycle ki line Common\Files\PFX_S7Cycles_<login>.csv
#                       me likhta hai. Helper sab aisi files jod kar (khata = ***aakhri 3 ank,
#                       pura number nahi) INVESTOR-ID data/_vps/s7cycles.csv me rakhta hai, sirf
#                       badalne par (aakhri 2000 cycle). Kuch nahi badalta, trade nahi chhoota.
#   v1.14 (28-Dec-2026) AUTO 4 VERSION (user: "jab 5va aayega tab pehla wala hata dena"):
#                       har naye commit ke deploy ke baad har MT5 ke MQL5\Experts me har
#                       EA (is repo ka) ke sabse naye 4 version + chart par lage rakho,
#                       baaki apne aap C:\SamuVpsHelper\old-ea\<terminal>\ (pakka delete
#                       nahi), dobara deploy nahi. $AutoKeep = 4 (0 = band). Kuch hata to
#                       INVESTOR-ID data/_vps/prune.json (mode auto). prune.json "keep" bhi.
#   v1.13 (28-Dec-2026) PURANE VERSION HATAO (user: "purane version hatane wala kaam start kar dena"):
#                       repo vps-cmd/prune.json {id, mode "dry"/"delete", files[]}.
#                       dry = har MT5 ke MQL5\Experts (sirf seedhi files) me is repo
#                       ke EA ke purane version ki list -> INVESTOR-ID data/_vps/prune.json.
#                       delete = sirf files[] me likhe + abhi bhi purane + kisi chart
#                       (.chr) par nahi lage -> C:\SamuVpsHelper\old-ea\<terminal>\ me
#                       (pakka delete nahi). Sabse naya version kabhi nahi. Hatayi file
#                       Helper dobara deploy nahi karta (state 'pruned').
#   v1.12 (28-Dec-2026) FIX: v1.11 ki pehli safai (13:17) chali par GitHub report
#                       "(409) Conflict" (usi pal heal.json bhi likha gaya). Ab
#                       cleanup.json / compile.json likhte waqt 409 par taaza sha
#                       leke 3 baar tak dobara (Put-GhFile).
#   v1.11 (28-Dec-2026) SAFAI (user: "haan, jod do" - VPS CPU 100%, memory 94%):
#                       repo vps-cmd/cleanup.json {id, mode "clean"/"report"} naya id
#                       aaye to (naye commit par, deploy / compile se PEHLE):
#                       MetaEditor, Firefox, 10 min se purani faltu PowerShell,
#                       faltu Node (SamuScanner / SamuCopy2 wala nahi) band.
#                       MetaTrader 5, Helper khud + uski install window, system
#                       process KABHI nahi. Restart kabhi nahi (sirf salah).
#                       Haal (memory pehle/baad, CPU, top 10 process, MT5 naam +
#                       MB, disk, salah) -> INVESTOR-ID data/_vps/cleanup.json.
#                       Account number / token report me nahi.
#                       + Helper ki purani copy 40 min se atki ho to use band
#                       karta hai (pehle ek atki copy Helper ko hamesha rok deti).
#                       + GitHub commit jaanch par 30 sec timeout.
#   v1.10 (21-Dec-2026) COMPILE HAAL GITHUB PAR (user: "naya version VPS pe aaya nahi"):
#                       app ka VPS Helper card Bridge v1.02 ke bina purana (BAND)
#                       dikhta hai, isliye compile ka nateeja ab GitHub par bhi:
#                       INVESTOR-ID data/_vps/compile.json (heal.json jaisa, wahi
#                       token). Har terminal: aakhri 12 compile + sab ERROR (error
#                       ki lines), helper log ki aakhri 10 line. Login / token /
#                       lamba path nahi. Badle tab, warna har 30 min.
#   v1.09 (03-Dec-2026) Copy Manager ke saath winshow.ps1 bhi (halka mode: MT5 khidki chhupana).
#   v1.08 (02-Dec-2026) COPY MANAGER DEPLOY (user: "VPS Helper pe bhej dena"):
#                       SAMUSIGNAL AI ke naye COPY page ka VPS Copy Manager
#                       (repo copy-manager/) C:\SamuCopy2 me: pehli baar Node
#                       (SamuScanner wala copy, warna download), config.json
#                       (SamuScanner ki fbUrl/fbAuth), Task "SamuCopyManager"
#                       (login par + har 1 min) aur chalu. Naye commit par naya
#                       manager.mjs / rules.mjs + restart.flag. Manager tabhi MT5
#                       chalata hai jab app me ye VPS chuna ho - warna chup.
#                       Log: "Copy Manager: ...".
#   v1.07 (25-Nov-2026) SCANNER DEPLOY (user: "VPS Helper se VPS pe bhi bhej do"):
#                       repo ki vps-scanner/scanner.mjs badle (naya commit) to
#                       turant C:\SamuScanner\scanner.mjs badalta hai (pehle
#                       scanner khud 6 ghante me leta tha) + engine\*.js (ab
#                       sentinelrules.js bhi - FX SENTINEL auto paper) GitHub
#                       Pages se taaza. Log: "Scanner deploy: ...".
#   v1.05 (18-Nov-2026) TOKEN HEAL (Investor Account Watcher ka 401):
#                       VPS ke sab MT5 terminal (chart profile .chr, presets
#                       .set, MQL5\Files, Common\Files) me GitHub token
#                       dhoondhta hai, har ek ko GitHub se jaanchta hai, jo
#                       INVESTOR-ID me likh sakta hai (push) wahi token har
#                       terminal ke MQL5\Files\investor_token.txt aur
#                       Common\Files\IW_gh_token.txt me rakhta hai (sirf
#                       jahan kharab / khaali ho). Watcher 60 sec me khud
#                       utha leta hai - phone se paste ki zarurat nahi.
#                       Token kabhi log / report me nahi. Har 10 min.
#   v1.04 (17-Nov-2026) SCANNER REPAIR: 16 Nov raat VPS ki C: disk bhar gayi
#                       thi, scanner apna naya version likhte waqt
#                       C:\SamuScanner\scanner.mjs 0 byte ho gayi -> AI AUTO ko
#                       signal band. Ab har run me jaanch: scanner.mjs (ya
#                       engine\*.js) khaali / adhoori ho to GitHub se sahi
#                       file laakar rakhta hai (disk me 50 MB se kam ho to nahi).
#   v1.03 (12-Nov-2026) .ex5 files bhi (vps-ea / copytrade-ea me rakhi .ex5
#                       seedha har terminal ke MQL5\Experts me copy, compile
#                       nahi). Naya helper version aate hi ek baar poora
#                       deploy dobara jaanchta hai (warna usi commit ki .ex5
#                       chhoot jaati).
#   v1.02 (01-Oct-2026) vps-ea folder bhi (FXBridgeEA wagairah).
#   v1.01 (30-Sep-2026) FIX: vps.json 32 MB ban rahi thi - Windows PowerShell 5
#                       Get-Content ki lines ke saath chhupi PSProvider/PSDrive
#                       details bhi JSON me likh deta hai. Ab sirf saada text.
#                       Report 200 KB se badi ho to logs chhote karke likhta hai.
#   v1.00 (30-Sep-2026) Pehla build.
#   v1.06 (19-Nov-2026) STRATEGY JSON: repo ke vps-files/ folder ki .json
#                       har terminal ke MQL5\Files me copy (compile nahi).
#                       GitHub pe file badle tabhi dobara copy. Pehla:
#                       vps-files/step-basket.json = Step Basket $10 FINAL
#                       (SAMU Universal EA v1.04 yahi padhta hai).
# ==================================================================

$HelperVer     = '1.21'
$Repo          = 'ankushchhajed7-cmd/samusignal'
$Branch        = 'main'
$DeployFolders = @('copytrade-ea', 'vps-ea') # repo ke in folders ki .mq5 / .ex5 VPS pe jaayengi
$FilesFolder   = 'vps-files'                # v1.06: is folder ki .json -> har terminal ka MQL5\Files
$SelfRepoPath  = 'vps-helper/SamuVpsHelper.ps1'
$LogTail       = 12                         # har terminal ke Experts log ki kitni lines

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Headers = @{ 'User-Agent' = 'SamuVpsHelper' }

$Base    = Split-Path -Parent $MyInvocation.MyCommand.Path
$StateF  = Join-Path $Base 'state.json'
$LogF    = Join-Path $Base 'helper.log'
$SrcDir  = Join-Path $Base 'src'
$TermRoot = Join-Path $env:APPDATA 'MetaQuotes\Terminal'
$Common  = Join-Path $TermRoot 'Common\Files\SamuCopy'
$OutF    = Join-Path $Common 'vps.json'

# ek saath do copy na chalein
$mtx = New-Object System.Threading.Mutex($false, 'Local\SamuVpsHelper')
$gotMtx = $false
try { $gotMtx = $mtx.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $gotMtx = $true }
$staleKilled = 0
if (-not $gotMtx) {
    # v1.11: purani Helper copy 40 min se zyada atki ho (jaise VPS bhara ho tab) to use band karo, warna Helper hamesha ruka rehta
    try {
        $stale = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue | Where-Object {
            ([int]$_.ProcessId -ne [int]$PID) -and (('' + $_.CommandLine) -match 'SamuVpsHelper\.ps1') -and (((Get-Date) - $_.CreationDate).TotalMinutes -gt 40) })
        foreach ($sp in $stale) { try { Stop-Process -Id ([int]$sp.ProcessId) -Force -ErrorAction Stop; $staleKilled++ } catch {} }
        if ($staleKilled -gt 0) {
            Start-Sleep -Seconds 2
            try { $gotMtx = $mtx.WaitOne(5000) } catch [System.Threading.AbandonedMutexException] { $gotMtx = $true }
        }
    } catch {}
    if (-not $gotMtx) { exit }
}

$script:RunLog = New-Object System.Collections.ArrayList
function Log([string]$m) {
    $line = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' ' + $m
    try { Add-Content -Path $LogF -Value $line -Encoding UTF8 } catch {}
    [void]$script:RunLog.Add($line)
    Write-Host $line
}
if ($staleKilled -gt 0) { Log ('Helper ki purani atki copy band ki (' + $staleKilled + ')') }

# ---------- text files (MT5 ke log UTF-16 hote hain) ----------
function Read-Text([string]$path, [int]$lastBytes = 0) {
    if (-not (Test-Path -LiteralPath $path)) { return '' }
    $fs = New-Object System.IO.FileStream($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]'ReadWrite, Delete')
    try {
        $len = $fs.Length
        $start = 0
        if ($lastBytes -gt 0 -and $len -gt $lastBytes) { $start = $len - $lastBytes; if ($start % 2 -ne 0) { $start++ } }
        $head = New-Object byte[] 2
        [void]$fs.Read($head, 0, 2)
        $uni = ($head[0] -eq 0xFF -and $head[1] -eq 0xFE) -or ($len -gt 1 -and $head[1] -eq 0)
        [void]$fs.Seek($start, [IO.SeekOrigin]::Begin)
        $n = [int]($len - $start)
        $buf = New-Object byte[] $n
        $got = 0
        while ($got -lt $n) { $r = $fs.Read($buf, $got, $n - $got); if ($r -le 0) { break }; $got += $r }
        if ($uni) { $t = [Text.Encoding]::Unicode.GetString($buf, 0, $got) } else { $t = [Text.Encoding]::UTF8.GetString($buf, 0, $got) }
        return $t.TrimStart([char]0xFEFF)
    } finally { $fs.Close() }
}

function Load-State {
    $h = @{}
    if (Test-Path -LiteralPath $StateF) {
        try {
            $o = (Get-Content -LiteralPath $StateF -Raw -Encoding UTF8) | ConvertFrom-Json
            foreach ($p in $o.PSObject.Properties) { $h[$p.Name] = $p.Value }
        } catch { }
    }
    return $h
}
function Save-State($h) {
    $json = $h | ConvertTo-Json -Depth 6 -Compress
    [IO.File]::WriteAllText($StateF, $json, (New-Object Text.UTF8Encoding($false)))
}

function Enc-Path([string]$p) { ($p -split '/' | ForEach-Object { [Uri]::EscapeDataString($_) }) -join '/' }

# ---------- MT5 terminals ----------
function Get-Terminals {
    $list = @()
    if (-not (Test-Path -LiteralPath $TermRoot)) { return $list }
    $procs = @()
    try { $procs = @(Get-Process terminal64 -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Path } catch { '' } }) } catch {}
    foreach ($d in (Get-ChildItem -LiteralPath $TermRoot -Directory)) {
        if ($d.Name -notmatch '^[0-9A-Fa-f]{32}$') { continue }
        if (-not (Test-Path -LiteralPath (Join-Path $d.FullName 'MQL5\Experts'))) { continue }
        $inst = (Read-Text (Join-Path $d.FullName 'origin.txt')).Trim()
        $ed = ''
        if ($inst) { $ed = Join-Path $inst 'metaeditor64.exe' }
        $ini = Read-Text (Join-Path $d.FullName 'config\common.ini')
        $login = ''; $server = ''
        if ($ini -match '(?m)^\s*Login\s*=\s*(\d+)') { $login = $matches[1] }
        if ($ini -match '(?m)^\s*Server\s*=\s*(.+?)\s*$') { $server = $matches[1] }
        $run = $false
        if ($inst) { foreach ($pp in $procs) { if ($pp -and $pp.StartsWith($inst, [StringComparison]::OrdinalIgnoreCase)) { $run = $true } } }
        $name = if ($inst) { Split-Path $inst -Leaf } else { $d.Name.Substring(0, 8) }
        $list += [pscustomobject]@{ Id = $d.Name.Substring(0, 8); Dir = $d.FullName; Inst = $inst; Editor = $ed; Name = $name; Login = $login; Server = $server; Run = $run }
    }
    return $list
}

# ---------- compile ----------
function Compile-File($t, [string]$dst) {
    $res = [ordered]@{ ok = $false; ne = 0; nw = 0; at = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); msg = @() }
    if (-not $t.Editor -or -not (Test-Path -LiteralPath $t.Editor)) { $res.ne = 1; $res.msg = @('metaeditor64.exe nahi mila: ' + $t.Inst); return $res }
    $log = Join-Path $Base 'compile.log'
    if (Test-Path -LiteralPath $log) { Remove-Item -LiteralPath $log -Force }
    $ex5 = [IO.Path]::ChangeExtension($dst, '.ex5')
    $before = [datetime]::MinValue
    if (Test-Path -LiteralPath $ex5) { $before = (Get-Item -LiteralPath $ex5).LastWriteTimeUtc }
    $inc = Join-Path $t.Dir 'MQL5'
    $argsList = @('/compile:"' + $dst + '"', '/log:"' + $log + '"', '/inc:"' + $inc + '"')
    $p = Start-Process -FilePath $t.Editor -ArgumentList $argsList -PassThru -WindowStyle Hidden
    if (-not $p.WaitForExit(180000)) { try { $p.Kill() } catch {}; $res.ne = 1; $res.msg = @('Compile 3 min me pura nahi hua'); return $res }
    Start-Sleep -Milliseconds 300
    $lines = @((Read-Text $log) -split "`r?`n" | Where-Object { $_.Trim() -ne '' })
    $errs  = @($lines | Where-Object { $_ -match '\berror\b' -and $_ -notmatch '^\s*result' -and $_ -notmatch '\b0 error' })
    $warns = @($lines | Where-Object { $_ -match '\bwarning\b' -and $_ -notmatch '^\s*result' })
    $ne = $errs.Count; $nw = $warns.Count
    $rl = @($lines | Where-Object { $_ -match 'result' }) | Select-Object -Last 1
    if ($rl -and $rl -match '(\d+)\s+error') { $ne = [int]$matches[1] }
    if ($rl -and $rl -match '(\d+)\s+warning') { $nw = [int]$matches[1] }
    $after = [datetime]::MinValue
    if (Test-Path -LiteralPath $ex5) { $after = (Get-Item -LiteralPath $ex5).LastWriteTimeUtc }
    $res.ne = $ne; $res.nw = $nw
    $res.ok = ($ne -eq 0 -and $after -gt $before)
    if (-not $res.ok -and $ne -eq 0) { $res.ne = 1; $errs = @('ex5 nahi bani') + $lines }
    $clean = @($errs | Select-Object -First 8 | ForEach-Object {
        $s = $_ -replace '^.*?\\([^\\]+\.mq[5h])', '$1'    # lamba path hatao (sirf file ka naam)
        if ($s.Length -gt 220) { $s = $s.Substring(0, 220) }
        $s })
    $res.msg = $clean
    return $res
}

# ---------- v1.04: VPS scanner repair ----------
$ScanDir   = 'C:\SamuScanner'
$ScanRaw   = 'https://raw.githubusercontent.com/ankushchhajed7-cmd/samusignal/main/vps-scanner/scanner.mjs'
$ScanPages = 'https://ankushchhajed7-cmd.github.io/SAMUSIGNAL-AI/src/'
$ScanEng   = @('symbols.js', 'data.js', 'engine.js', 'ai.js', 'candlerules.js', 'sentinelrules.js')   # v1.07: + sentinelrules
function Test-GoodFile([string]$f, [int]$minLen, [string[]]$must) {
    if (-not (Test-Path -LiteralPath $f)) { return $false }
    if ((Get-Item -LiteralPath $f).Length -lt $minLen) { return $false }
    $t = [IO.File]::ReadAllText($f)
    foreach ($m in $must) { if ($t.IndexOf($m) -lt 0) { return $false } }
    return $true
}
function Fix-File([string]$url, [string]$dst, [int]$minLen, [string[]]$must) {
    $tmp = $dst + '.fix'
    try {
        Invoke-WebRequest -Uri $url -OutFile $tmp -Headers $Headers -UseBasicParsing
        if (Test-GoodFile $tmp $minLen $must) {
            Move-Item -LiteralPath $tmp -Destination $dst -Force
            Log ('Scanner repair: ' + (Split-Path $dst -Leaf) + ' GitHub se dobara rakhi')
            return $true
        }
        Log ('Scanner repair: ' + (Split-Path $dst -Leaf) + ' download theek nahi aaya')
    } catch { Log ('Scanner repair ERROR: ' + (Split-Path $dst -Leaf) + ' - ' + $_.Exception.Message) }
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    return $false
}
function Repair-Scanner {
    if (-not (Test-Path -LiteralPath $ScanDir)) { return }
    try {
        $drv = Get-PSDrive -Name $ScanDir.Substring(0, 1) -ErrorAction SilentlyContinue
        if ($drv -and $drv.Free -lt 50MB) { Log 'Scanner repair: disk me 50 MB se kam jagah - pehle jagah khaali karo'; return }
    } catch {}
    $sf = Join-Path $ScanDir 'scanner.mjs'
    if (-not (Test-GoodFile $sf 10000 @('VPS Scanner v', 'Promise.all([pMain'))) {
        Log 'Scanner repair: scanner.mjs khaali / adhoori mili'
        [void](Fix-File $ScanRaw $sf 10000 @('VPS Scanner v', 'Promise.all([pMain'))
    }
    $ed = Join-Path $ScanDir 'engine'
    if (Test-Path -LiteralPath $ed) {
        foreach ($e in $ScanEng) {
            $ef = Join-Path $ed $e
            if (-not (Test-GoodFile $ef 300 @('export '))) {
                Log ('Scanner repair: engine\' + $e + ' khaali / adhoori mili')
                [void](Fix-File ($ScanPages + $e) $ef 300 @('export '))
            }
        }
    }
}


# ---------- v1.08: COPY MANAGER deploy (SAMUSIGNAL AI 🔁 COPY page) ----------
$CmDir = 'C:\SamuCopy2'
function Deploy-CopyManager([string]$commit) {
    $node = Join-Path $CmDir 'node\node.exe'
    New-Item -ItemType Directory -Path $CmDir -Force | Out-Null
    if (-not (Test-Path -LiteralPath $node)) {
        $scanNode = Join-Path $ScanDir 'node'
        if (Test-Path -LiteralPath (Join-Path $scanNode 'node.exe')) {
            Copy-Item -LiteralPath $scanNode -Destination (Join-Path $CmDir 'node') -Recurse -Force
            Log 'Copy Manager: Node SamuScanner se copy hua'
        } else {
            $nv = 'v22.11.0'
            $zip = Join-Path $env:TEMP 'samucopy-node.zip'
            Invoke-WebRequest -Uri "https://nodejs.org/dist/$nv/node-$nv-win-x64.zip" -OutFile $zip -Headers $Headers -UseBasicParsing
            $tmp = Join-Path $env:TEMP 'samucopy-node'
            if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
            Expand-Archive -Path $zip -DestinationPath $tmp -Force
            Move-Item (Join-Path $tmp "node-$nv-win-x64") (Join-Path $CmDir 'node')
            Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue
            Log 'Copy Manager: Node download hua'
        }
    }
    # manager + rules (dono theek aaye tabhi badlo)
    $changed = $false
    foreach ($f in @(@('rules.mjs', 'SAMUCOPY_RULES_OK'), @('manager.mjs', 'VPS COPY MANAGER'), @('winshow.ps1', 'SamuWin'))) {
        $dst = Join-Path $CmDir $f[0]; $tmp = $dst + '.dl'
        Invoke-WebRequest -Uri ("https://raw.githubusercontent.com/$Repo/$commit/copy-manager/" + $f[0]) -OutFile $tmp -Headers $Headers -UseBasicParsing
        if (-not (Test-GoodFile $tmp 500 @($f[1]))) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue; Log ('Copy Manager: ' + $f[0] + ' adhoori aayi'); return $false }
        $same = (Test-Path -LiteralPath $dst) -and ((Get-FileHash -LiteralPath $tmp).Hash -eq (Get-FileHash -LiteralPath $dst).Hash)
        if ($same) { Remove-Item -LiteralPath $tmp -Force } else { Move-Item -LiteralPath $tmp -Destination $dst -Force; $changed = $true }
    }
    # config (pehli baar) - SamuScanner wali Firebase
    $cfg = Join-Path $CmDir 'config.json'
    if (-not (Test-Path -LiteralPath $cfg)) {
        $fbUrl = 'https://forexdiagnosis-default-rtdb.asia-southeast1.firebasedatabase.app'; $fbAuth = ''
        try { $sc = Get-Content -LiteralPath (Join-Path $ScanDir 'config.json') -Raw | ConvertFrom-Json
              if ($sc.fbUrl) { $fbUrl = $sc.fbUrl }; if ($sc.fbAuth -and $sc.fbAuth -notmatch 'YAHAN') { $fbAuth = $sc.fbAuth } } catch {}
        if (-not $fbAuth) { Log 'Copy Manager: SamuScanner config me fbAuth nahi mila - C:\SamuCopy2\config.json me fbAuth daalo' }
        $o = [ordered]@{ fbUrl = $fbUrl; fbAuth = $fbAuth; mt5Path = ''; branch = $Branch }
        Set-Content -LiteralPath $cfg -Value (($o | ConvertTo-Json) -replace "`r?`n", "`r`n") -Encoding ASCII
    }
    # chhupa chalane wala + Task Scheduler (pehli baar)
    $vbsF = Join-Path $CmDir 'run.vbs'
    $vbs = 'CreateObject("WScript.Shell").Run """' + $node + '"" ""' + (Join-Path $CmDir 'manager.mjs') + '""", 0, False'
    Set-Content -LiteralPath $vbsF -Value $vbs -Encoding ASCII
    if (-not (Get-ScheduledTask -TaskName 'SamuCopyManager' -ErrorAction SilentlyContinue)) {
        $act = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument ('"' + $vbsF + '"') -WorkingDirectory $CmDir
        $t1  = New-ScheduledTaskTrigger -AtLogOn
        $t2  = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddMinutes(1)) -RepetitionInterval (New-TimeSpan -Minutes 1) -RepetitionDuration (New-TimeSpan -Days 3650)
        $usr = $env:USERNAME
        if ($env:USERDOMAIN) { $usr = $env:USERDOMAIN + '\' + $env:USERNAME }
        $pr  = New-ScheduledTaskPrincipal -UserId $usr -LogonType Interactive -RunLevel Limited
        $set = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -StartWhenAvailable
        Register-ScheduledTask -TaskName 'SamuCopyManager' -Action $act -Trigger @($t1, $t2) -Principal $pr -Settings $set -Force | Out-Null
        Log 'Copy Manager: Task Scheduler me "SamuCopyManager" bana (har 1 min jaanch)'
    }
    # chalu manager ko naya version -> restart.flag (lock taaza ho tabhi, warna naya manager khud band ho jaata)
    $lock = Join-Path $CmDir 'manager.lock'
    if ($changed -and (Test-Path -LiteralPath $lock) -and (((Get-Date) - (Get-Item -LiteralPath $lock).LastWriteTime).TotalSeconds -lt 30)) {
        Set-Content -LiteralPath (Join-Path $CmDir 'restart.flag') -Value '1' -Encoding ASCII
        Log 'Copy Manager: naya version rakha - chalu manager restart hoga'
    } elseif ($changed) { Log 'Copy Manager: naya version rakha' }
    Start-Process -FilePath 'wscript.exe' -ArgumentList ('"' + $vbsF + '"') -WindowStyle Hidden
    return $true
}

# ---------- v1.05 TOKEN HEAL (Investor Account Watcher) ----------
$HealRepo  = 'ankushchhajed7-cmd/INVESTOR-ID'
$HealFile  = 'investor_token.txt'
$HealCommon = Join-Path $TermRoot 'Common\Files\IW_gh_token.txt'
function Test-GhToken([string]$tok) {
    # 2 = likh sakta hai (push), 1 = sirf padh sakta, 0 = kharab / 401
    try {
        $h = @{ 'User-Agent' = 'SamuVpsHelper'; 'Accept' = 'application/vnd.github+json'; 'Authorization' = ('Bearer ' + $tok) }
        $r = Invoke-RestMethod -Uri ("https://api.github.com/repos/$HealRepo") -Headers $h -UseBasicParsing -TimeoutSec 15
        if ($r.permissions -and $r.permissions.push) { return 2 }
        return 1
    } catch { return 0 }
}
function Get-TokCandidates([string]$text) {
    $out = @()
    if (-not $text) { return $out }
    foreach ($m in [regex]::Matches($text, 'github_pat_[A-Za-z0-9_]{60,}')) { $out += $m.Value }
    foreach ($m in [regex]::Matches($text, '(?<![A-Za-z0-9_])ghp_[A-Za-z0-9]{36}(?![A-Za-z0-9])')) { $out += $m.Value }
    return $out
}
function Write-TokFile([string]$path, [string]$tok) {
    $dir = Split-Path -Parent $path
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [IO.File]::WriteAllText($path, $tok, (New-Object Text.ASCIIEncoding))
}
function Heal-Tokens($terms) {
    $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    if ($state['healAt'] -and ($now - [long]$state['healAt']) -lt 600) { return }
    $state['healAt'] = $now
    # 1. sab jagah se token ikattha (kahan mila - sirf ginti log hogi)
    $cands = New-Object System.Collections.ArrayList
    $files = @()
    if (Test-Path -LiteralPath $HealCommon) { $files += $HealCommon }
    foreach ($t in $terms) {
        foreach ($sub in @('MQL5\Profiles', 'MQL5\Presets', 'MQL5\Files')) {
            $d = Join-Path $t.Dir $sub
            if (-not (Test-Path -LiteralPath $d)) { continue }
            $files += @(Get-ChildItem -LiteralPath $d -Recurse -File -ErrorAction SilentlyContinue |
                Where-Object { ($_.Extension -in @('.chr', '.set', '.txt', '.tpl')) -and $_.Length -lt 2MB } | ForEach-Object { $_.FullName })
        }
    }
    foreach ($f in $files) {
        try { foreach ($c in (Get-TokCandidates (Read-Text $f))) { if (-not $cands.Contains($c)) { [void]$cands.Add($c) } } } catch {}
    }
    if ($cands.Count -eq 0) { Log 'Token heal: VPS par koi GitHub token nahi mila'; return }
    # 2. jaancho - pehle wo jo abhi Common me hai
    $good = ''
    $nBad = 0
    foreach ($c in @($cands | Select-Object -First 25)) {
        $r = Test-GhToken $c
        if ($r -eq 2) { $good = $c; break } else { $nBad++ }
    }
    if (-not $good) { Log ('Token heal: ' + $cands.Count + ' token mile, koi bhi INVESTOR-ID me likh nahi sakta (sab 401 / sirf padhne wale)'); $state['heal'] = 'koi sahi token nahi'; return }
    # 3. jahan kharab / khaali ho wahan sahi token rakho
    $fixed = @()
    $cur = ''
    if (Test-Path -LiteralPath $HealCommon) { $cur = (Read-Text $HealCommon).Trim() }
    if ($cur -ne $good) { try { Write-TokFile $HealCommon $good; $fixed += 'Common' } catch { Log ('Token heal: Common me likh nahi paya - ' + $_.Exception.Message) } }
    foreach ($t in $terms) {
        $tf = Join-Path $t.Dir ('MQL5\Files\' + $HealFile)
        $old = ''
        if (Test-Path -LiteralPath $tf) { $old = (Read-Text $tf).Trim() }
        if ($old -eq $good) { continue }
        # sirf un terminal me jahan Investor Watcher laga hai / file pehle se hai / login hai
        $hasWatcher = (Test-Path -LiteralPath $tf) -or (@(Get-ChildItem -LiteralPath (Join-Path $t.Dir 'MQL5\Profiles') -Recurse -Filter '*.chr' -ErrorAction SilentlyContinue |
            Where-Object { (Read-Text $_.FullName) -match 'Investor Account Watcher' }).Count -gt 0)
        if (-not $hasWatcher) { continue }
        if ($old -and (Test-GhToken $old) -eq 2) { continue }      # uska apna token bhi chalta hai - mat chhedo
        try { Write-TokFile $tf $good; $fixed += ($t.Name + '/' + $t.Login.Substring([Math]::Max(0, $t.Login.Length - 4))) } catch { Log ('Token heal: ' + $t.Name + ' me likh nahi paya - ' + $_.Exception.Message) }
    }
    $msg = 'Token heal: ' + $cands.Count + ' token mile, sahi token mila (' + $nBad + ' kharab chhode)'
    if ($fixed.Count -gt 0) { $msg += '; theek kiya: ' + ($fixed -join ', ') } else { $msg += '; sab jagah pehle se sahi' }
    Log $msg
    $state['heal'] = $msg
    # 4. GitHub par chhoti report (token nahi, sirf haal) - Claude dekh sake
    try {
        $body = [ordered]@{ at = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'); helper = $HelperVer; found = $cands.Count; bad = $nBad; fixed = @($fixed); msg = $msg } | ConvertTo-Json -Compress
        $b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($body))
        $h = @{ 'User-Agent' = 'SamuVpsHelper'; 'Accept' = 'application/vnd.github+json'; 'Authorization' = ('Bearer ' + $good) }
        $url = "https://api.github.com/repos/$HealRepo/contents/data/_vps/heal.json"
        $sha = $null
        try { $sha = (Invoke-RestMethod -Uri $url -Headers $h -UseBasicParsing -TimeoutSec 15).sha } catch {}
        $put = [ordered]@{ message = 'vps token heal'; content = $b64; branch = 'main' }
        if ($sha) { $put.sha = $sha }
        Invoke-RestMethod -Method Put -Uri $url -Headers $h -Body ($put | ConvertTo-Json -Compress) -ContentType 'application/json' -UseBasicParsing -TimeoutSec 20 | Out-Null
    } catch {}
}

# ---------- v1.11: SAFAI (VPS ki memory khaali) - GitHub vps-cmd/cleanup.json se ----------
#  Claude / aap repo me vps-cmd/cleanup.json badlo (naya "id") -> agle run me:
#   mode "report" = sirf haal padho (kuch band nahi)
#   mode "clean"  = MetaEditor, Firefox, faltu PowerShell, faltu Node band + haal
#  KABHI band nahi: MetaTrader 5 (terminal64 / terminal), Helper khud aur uske
#  maa-baap process, SamuScanner / SamuCopy2 ka Node, Windows ke system process.
#  Nateeja: INVESTOR-ID data/_vps/cleanup.json (account number nahi). Restart kabhi nahi.
$CmdRepoPath = 'vps-cmd/cleanup.json'
$NeverClose  = @('terminal64.exe', 'terminal.exe', 'csrss.exe', 'winlogon.exe', 'wininit.exe', 'services.exe', 'lsass.exe',
                 'svchost.exe', 'explorer.exe', 'dwm.exe', 'rdpclip.exe', 'smss.exe', 'system', 'wscript.exe', 'conhost.exe')
function Get-MemInfo {
    try {
        $os = Get-CimInstance Win32_OperatingSystem
        $tot = [math]::Round($os.TotalVisibleMemorySize / 1024); $free = [math]::Round($os.FreePhysicalMemory / 1024)
        $up = [math]::Round(((Get-Date) - $os.LastBootUpTime).TotalDays, 1)
        $pct = 0; if ($tot -gt 0) { $pct = [math]::Round(100 * ($tot - $free) / $tot) }
        return [ordered]@{ totMB = $tot; freeMB = $free; usedPct = $pct; upDays = $up }
    } catch { return $null }
}
function Get-CpuPct {
    try { return [int]((Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average) } catch { return -1 }
}
function Get-SafaiPick($procs, [hashtable]$opt) {
    # Helper khud + uske maa-baap (install wali PowerShell window bhi) - kabhi nahi
    $keep = @{}
    $byId = @{}
    foreach ($p in $procs) { $byId[[int]$p.ProcessId] = $p }
    $cur = [int]$PID
    for ($i = 0; $i -lt 10 -and $cur -gt 0; $i++) {
        $keep[$cur] = $true
        if (-not $byId.ContainsKey($cur)) { break }
        $cur = [int]$byId[$cur].ParentProcessId
    }
    $out = @()
    foreach ($p in $procs) {
        $id = [int]$p.ProcessId
        $n = ('' + $p.Name).ToLower()
        if ($keep.ContainsKey($id)) { continue }
        if ($NeverClose -contains $n) { continue }
        $cl = '' + $p.CommandLine; $ex = '' + $p.ExecutablePath
        $ageMin = 999
        try { $ageMin = ((Get-Date) - $p.CreationDate).TotalMinutes } catch {}
        $why = ''
        if ($n -in @('metaeditor64.exe', 'metaeditor.exe')) {
            # Copy Manager (SamuCopy2 ka Node) bhi compile ke liye MetaEditor chalata hai - use nahi chhedte
            $par = $null; if ($byId.ContainsKey([int]$p.ParentProcessId)) { $par = $byId[[int]$p.ParentProcessId] }
            $parSamu = $par -and ((('' + $par.ExecutablePath) + ' ' + ('' + $par.CommandLine)) -match '(?i)SamuCopy2|SamuScanner|SamuVpsHelper')
            if ($opt.editor -and ([int]$p.ParentProcessId -ne [int]$PID) -and -not $parSamu) { $why = 'MetaEditor' }
        } elseif ($n -eq 'firefox.exe') {
            if ($opt.firefox) { $why = 'Firefox' }
        } elseif ($n -in @('powershell.exe', 'pwsh.exe', 'powershell_ise.exe')) {
            if ($opt.powershell -and $ageMin -ge 10 -and ($cl -notmatch 'SamuVpsHelper|SamuCopy|SamuScanner|winshow')) { $why = 'PowerShell' }
        } elseif ($n -in @('metatester64.exe', 'metatester.exe')) {
            # v1.16: MT5 Strategy Tester agent - sirf jab command me "tester": true ho (backtest beech me ruk jaata hai)
            if ($opt.tester) { $why = 'Tester' }
        } elseif ($n -eq 'node.exe') {
            if ($opt.node -and ($ex -notmatch '(?i)\\SamuScanner\\|\\SamuCopy2\\') -and ($cl -notmatch '(?i)SamuScanner|SamuCopy2|scanner\.mjs|manager\.mjs')) { $why = 'Node' }
        }
        if ($why) { $out += [pscustomobject]@{ Id = $id; Name = $p.Name; Why = $why; MB = [math]::Round($p.WorkingSetSize / 1MB) } }
    }
    return $out
}
function Put-GhFile([string]$url, [string]$b64, [string]$msg, $h) {
    # v1.12: 409 Conflict (usi pal heal.json / compile.json bhi likh rahe the) -> taaza sha leke 3 baar tak dobara
    for ($try = 1; $try -le 3; $try++) {
        $sha = $null
        try { $sha = (Invoke-RestMethod -Uri $url -Headers $h -UseBasicParsing -TimeoutSec 15).sha } catch {}
        $put = [ordered]@{ message = $msg; content = $b64; branch = 'main' }
        if ($sha) { $put.sha = $sha }
        try {
            Invoke-RestMethod -Method Put -Uri $url -Headers $h -Body ($put | ConvertTo-Json -Compress) -ContentType 'application/json' -UseBasicParsing -TimeoutSec 20 | Out-Null
            return
        } catch {
            $code = 0; try { $code = [int]$_.Exception.Response.StatusCode } catch {}
            if (($code -ne 409 -and $code -ne 422) -or $try -eq 3) { throw }
            Start-Sleep -Seconds (3 * $try)
        }
    }
}
function Run-Safai($cmd, [string]$tok) {
    $mode = 'report'
    if (('' + $cmd.mode).ToLower() -eq 'clean') { $mode = 'clean' }
    $opt = @{ editor = $true; firefox = $true; powershell = $true; node = $true; tester = $false }
    foreach ($k in @('editor', 'firefox', 'powershell', 'node', 'tester')) { if ($null -ne $cmd.$k) { $opt[$k] = [bool]$cmd.$k } }
    $mem1 = Get-MemInfo; $cpu1 = Get-CpuPct
    $procs = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue)
    $closed = @(); $failed = @()
    if ($mode -eq 'clean') {
        foreach ($x in @(Get-SafaiPick $procs $opt)) {
            try { Stop-Process -Id $x.Id -Force -ErrorAction Stop; $closed += [ordered]@{ name = [string]$x.Name; why = $x.Why; mb = [int]$x.MB } }
            catch { if (Get-Process -Id $x.Id -ErrorAction SilentlyContinue) { $failed += [ordered]@{ name = [string]$x.Name; why = $x.Why; err = ('' + $_.Exception.Message).Substring(0, [Math]::Min(120, ('' + $_.Exception.Message).Length)) } } }
        }
        Start-Sleep -Seconds 4
        $procs = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue)
    }
    $mem2 = Get-MemInfo; $cpu2 = Get-CpuPct
    # sabse bhaari 10 process
    $top = @($procs | Sort-Object WorkingSetSize -Descending | Select-Object -First 10 | ForEach-Object { [ordered]@{ name = [string]$_.Name; mb = [int][math]::Round($_.WorkingSetSize / 1MB) } })
    # MT5 terminal: sirf naam (folder) + memory, account number nahi
    $mt = @()
    $tl = @(Get-Terminals)
    foreach ($p in @($procs | Where-Object { ('' + $_.Name).ToLower() -in @('terminal64.exe', 'terminal.exe') })) {
        $ex = '' + $p.ExecutablePath
        $nm = ''
        if ($ex) { $nm = Split-Path (Split-Path $ex -Parent) -Leaf }
        $srv = ''
        foreach ($t in $tl) { if ($t.Inst -and $ex.StartsWith($t.Inst, [StringComparison]::OrdinalIgnoreCase)) { $srv = '' + $t.Server } }
        $mt += [ordered]@{ name = $nm; server = $srv; mb = [int][math]::Round($p.WorkingSetSize / 1MB) }
    }
    # v1.16: Strategy Tester agent (metatester) - kaun chalaya, kitni memory + Tester folder ka size
    $byPid = @{}; foreach ($q in $procs) { $byPid[[int]$q.ProcessId] = $q }
    $testers = @()
    foreach ($q in @($procs | Where-Object { ('' + $_.Name).ToLower() -in @('metatester64.exe', 'metatester.exe') })) {
        $par = ''; if ($byPid.ContainsKey([int]$q.ParentProcessId)) { $par = '' + $byPid[[int]$q.ParentProcessId].Name }
        $ag = ''; if (('' + $q.CommandLine) -match '(?i)(/address:\S+|/port:\S+|Agent-\S+)') { $ag = $matches[1] }
        $up = -1; try { $up = [math]::Round(((Get-Date) - $q.CreationDate).TotalHours, 1) } catch {}
        $exd = ''; if ($q.ExecutablePath) { $exd = Split-Path (Split-Path ('' + $q.ExecutablePath) -Parent) -Leaf }
        $testers += [ordered]@{ mb = [int][math]::Round($q.WorkingSetSize / 1MB); parent = $par; folder = $exd; agent = $ag; hours = $up }
    }
    $tgb = -1
    try {
        $td = Join-Path $env:APPDATA 'MetaQuotes\Tester'
        if (Test-Path -LiteralPath $td) { $tgb = [math]::Round(((Get-ChildItem -LiteralPath $td -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum) / 1GB, 2) }
    } catch {}
    $disk = -1
    try { $disk = [math]::Round((Get-PSDrive -Name C -ErrorAction Stop).Free / 1GB, 1) } catch {}

    # v1.19: MT5 ki khidki kahan hai (session, dikh rahi / minimize / screen ke bahar) + Helper / explorer ka session
    $win = [ordered]@{ helperSession = -1; explorer = @(); mt5 = @() }
    try { $win.helperSession = (Get-Process -Id $PID).SessionId } catch {}
    try { $win.explorer = @(Get-Process explorer -ErrorAction SilentlyContinue | ForEach-Object { [ordered]@{ session = $_.SessionId; responding = [bool]$_.Responding; mb = [int][math]::Round($_.WorkingSet64 / 1MB) } }) } catch {}
    try {
        if (-not ([System.Management.Automation.PSTypeName]'SamuWin2').Type) {
            Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class SamuWin2 {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
}
"@ -Language CSharp
        }
    } catch {}
    try {
        $tl2 = @(Get-Terminals)
        foreach ($q in @(Get-Process terminal64 -ErrorAction SilentlyContinue)) {
            $o = [ordered]@{ name = ''; session = $q.SessionId; window = ($q.MainWindowHandle -ne 0); responding = [bool]$q.Responding; title = '' }
            try { $ex = '' + $q.Path; if ($ex) { $o.name = Split-Path (Split-Path $ex -Parent) -Leaf } } catch {}
            try { $tt = '' + $q.MainWindowTitle; $o.title = ($tt -replace '\d{5,}', '***') } catch {}
            if ($q.MainWindowHandle -ne 0) {
                try {
                    $h = $q.MainWindowHandle
                    $o.visible = [SamuWin2]::IsWindowVisible($h); $o.minimized = [SamuWin2]::IsIconic($h)
                    $r = New-Object SamuWin2+RECT; [void][SamuWin2]::GetWindowRect($h, [ref]$r)
                    $o.rect = ('' + $r.L + ',' + $r.T + ',' + $r.R + ',' + $r.B)
                } catch {}
            }
            $win.mt5 += $o
        }
        $runNames = @($win.mt5 | ForEach-Object { $_.name })
        $win.notRunning = @($tl2 | Where-Object { $_.Inst -and ($runNames -notcontains (Split-Path $_.Inst -Leaf)) } | ForEach-Object { Split-Path $_.Inst -Leaf })
    } catch {}
    # v1.18: Remote Desktop + IPBan ka haal (sirf padhna; kuch unban / firewall badlaav nahi). IP poore nahi, sirf pehle 2 hisse.
    $rdp = [ordered]@{}
    function Mask-Ip([string]$t) { return ([regex]::Replace($t, '\b(\d{1,3})\.(\d{1,3})\.\d{1,3}\.\d{1,3}\b', '$1.$2.x.x')) }
    try { $sv = Get-Service -Name TermService -ErrorAction Stop; $rdp.termService = '' + $sv.Status } catch { $rdp.termService = 'nahi mila' }
    $port = 3389
    try { $pv = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp' -Name PortNumber -ErrorAction Stop).PortNumber; if ($pv) { $port = [int]$pv } } catch {}
    $rdp.port = $port
    try { $rdp.listening = (@(Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction Stop).Count -gt 0) } catch { $rdp.listening = $null }
    try { $rdp.established = @(Get-NetTCPConnection -State Established -LocalPort $port -ErrorAction Stop).Count } catch { $rdp.established = 0 }
    try { $deny = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' -Name fDenyTSConnections -ErrorAction Stop).fDenyTSConnections; $rdp.rdpAllowed = ($deny -eq 0) } catch {}
    try {
        $qs = @(& query session 2>$null | Select-Object -Skip 1)
        $st = @{}
        foreach ($l in $qs) { foreach ($w in @('Active', 'Disc', 'Listen', 'Conn', 'Down')) { if ($l -match ('\b' + $w + '\b')) { $st[$w] = 1 + [int]$st[$w] } } }
        $rdp.sessions = $st
    } catch {}
    try {
        $fr = @(Get-NetFirewallRule -ErrorAction Stop | Where-Object { ('' + $_.DisplayName) -like 'IPBan*' -or ('' + $_.Name) -like 'IPBan*' })
        $rdp.ipbanRules = $fr.Count
        $nb = 0
        foreach ($r in @($fr | Where-Object { ('' + $_.DisplayName + $_.Name) -match '(?i)block' -and $_.Enabled -eq 'True' })) {
            try { $nb += @(($r | Get-NetFirewallAddressFilter -ErrorAction Stop).RemoteAddress | Where-Object { $_ -and $_ -ne 'Any' }).Count } catch {}
        }
        $rdp.ipbanBlocked = $nb
        $al = @($fr | Where-Object { ('' + $_.DisplayName + $_.Name) -match '(?i)allow' } | ForEach-Object { '' + $_.DisplayName })
        $rdp.ipbanAllowRules = @($al | Select-Object -First 5)
    } catch { $rdp.ipbanRules = 'padh nahi paya' }
    try {
        $svcB = Get-CimInstance Win32_Service -Filter "Name like '%IPBan%'" -ErrorAction Stop | Select-Object -First 1
        if ($svcB) {
            $rdp.ipbanService = '' + $svcB.State
            $idir = Split-Path ((('' + $svcB.PathName) -replace '"', '') -replace '\s+-.*$', '') -Parent
            $lf = @(Get-ChildItem -LiteralPath $idir -Filter '*.txt' -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '(?i)log' } | Sort-Object LastWriteTime -Descending | Select-Object -First 1)
            if ($lf) {
                $ll = @((Read-Text $lf[0].FullName 65536) -split "`r?`n" | Where-Object { $_ -match '(?i)ban|fail' } | Select-Object -Last 12 | ForEach-Object { $x = Mask-Ip ('' + $_); if ($x.Length -gt 180) { $x = $x.Substring(0, 180) }; $x })
                $rdp.ipbanLog = @($ll)
            }
        }
    } catch {}
    # v1.17: CPU kaun kha raha (3 sec ka namoona), kaun "Not Responding", commit (RAM + pagefile), disk queue
    $cpuTop = @(); $hung = @(); $commit = -1; $dq = -1
    try {
        $ncpu = [Environment]::ProcessorCount; if ($ncpu -lt 1) { $ncpu = 1 }
        $t0 = @{}; foreach ($q in @(Get-Process -ErrorAction SilentlyContinue)) { try { $t0[$q.Id] = $q.TotalProcessorTime.TotalMilliseconds } catch {} }
        Start-Sleep -Seconds 3
        $rows = @()
        foreach ($q in @(Get-Process -ErrorAction SilentlyContinue)) {
            try {
                if (-not $t0.ContainsKey($q.Id)) { continue }
                $d = $q.TotalProcessorTime.TotalMilliseconds - $t0[$q.Id]
                $rows += [pscustomobject]@{ n = $q.ProcessName; pct = [math]::Round(100 * $d / (3000 * $ncpu), 1); mb = [int][math]::Round($q.WorkingSet64 / 1MB) }
            } catch {}
        }
        $cpuTop = @($rows | Sort-Object pct -Descending | Select-Object -First 8 | ForEach-Object { [ordered]@{ name = $_.n; cpu = $_.pct; mb = $_.mb } })
        $cpuCores = $ncpu
    } catch {}
    try { $hung = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 -and -not $_.Responding } | ForEach-Object { '' + $_.ProcessName }) } catch {}
    try { $os2 = Get-CimInstance Win32_OperatingSystem; $commit = [math]::Round(100 * ($os2.TotalVirtualMemorySize - $os2.FreeVirtualMemory) / $os2.TotalVirtualMemorySize) } catch {}
    try { $dq = [math]::Round((Get-CimInstance Win32_PerfFormattedData_PerfDisk_PhysicalDisk -Filter "Name='_Total'" -ErrorAction Stop).CurrentDiskQueueLength, 1) } catch {}
    $tips = @()
    $ramGb = 0; if ($mem2) { $ramGb = [math]::Round($mem2.totMB / 1024, 1) }
    if ($mt.Count -gt 2) { $tips += ('' + $mt.Count + ' MT5 chalu hain - ' + $ramGb + ' GB RAM par 2-3 rakho; jo kaam ka nahi wo aap khud band karo (Helper MT5 band nahi karta)') }
    foreach ($tq in $testers) { $tips += ('Strategy Tester (metatester) ~' + $tq.mb + ' MB le raha (' + $tq.hours + ' ghante se, ' + $tq.parent + ') - backtest na chal raha ho to "tester": true se band karwa sakte') }
    if ($tgb -ge 1) { $tips += ('Tester folder ' + $tgb + ' GB (purana backtest data)') }
    if ($mem2 -and $mem2.upDays -ge 7) { $tips += ('VPS ' + $mem2.upDays + ' din se bina restart - hafte me ek baar restart (aap khud, trade dekh kar)') }
    if ($mem2 -and $mem2.usedPct -ge 85) { $tips += ('Safai ke baad bhi memory ' + $mem2.usedPct + '% - aur MT5 band karne padenge') }
    if ($rdp.termService -and $rdp.termService -ne 'Running') { $tips += ('Remote Desktop service: ' + $rdp.termService) }
    if ($rdp.listening -eq $false) { $tips += ('Remote Desktop port ' + $rdp.port + ' par koi sun nahi raha') }
    if ($rdp.ipbanBlocked -gt 0) { $tips += ('IPBan ne ' + $rdp.ipbanBlocked + ' IP block kiye hain - aapka IP bhi ho sakta hai') }
    if ($hung.Count -gt 0) { $tips += ('Not Responding: ' + ($hung -join ', ')) }
    if ($commit -ge 90) { $tips += ('Commit (RAM + pagefile) ' + $commit + '% - naye program khulne me dikkat') }
    if ($cpuTop.Count -gt 0 -and $cpuTop[0].cpu -ge 50) { $tips += ('CPU sabse zyada: ' + $cpuTop[0].name + ' ' + $cpuTop[0].cpu + '%') }
    if ($disk -ge 0 -and $disk -lt 5) { $tips += ('C: me sirf ' + $disk + ' GB khaali') }
    if (@($procs | Where-Object { ('' + $_.Name) -match '^firefox' }).Count -gt 0 -and $mode -eq 'clean' -and $opt.firefox) { $tips += 'Firefox abhi bhi chalu (shayad dobara khula)' }
    $freed = 0; foreach ($c in $closed) { $freed += [int]$c.mb }
    $msg = 'Safai (' + $mode + '): ' + $closed.Count + ' band (~' + $freed + ' MB)'
    if ($mem1 -and $mem2) { $msg += ', memory ' + $mem1.usedPct + '% -> ' + $mem2.usedPct + '%' }
    $msg += ', MT5 chalu ' + $mt.Count
    if ($failed.Count) { $msg += ', ' + $failed.Count + ' band nahi hue' }
    Log $msg
    $body = [ordered]@{
        at = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'); helper = $HelperVer; id = ('' + $cmd.id); mode = $mode
        before = [ordered]@{ mem = $mem1; cpu = $cpu1 }; after = [ordered]@{ mem = $mem2; cpu = $cpu2 }
        closed = @($closed); failed = @($failed); mt5 = @($mt); testers = @($testers); testerGB = $tgb; cpuTop = @($cpuTop); cores = $cpuCores; notResponding = @($hung); commitPct = $commit; diskQueue = $dq; rdp = $rdp; win = $win; top = @($top); diskFreeGB = $disk; tips = @($tips); msg = $msg
    } | ConvertTo-Json -Depth 6 -Compress
    if ($tok) {
        try {
            $b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($body))
            $h = @{ 'User-Agent' = 'SamuVpsHelper'; 'Accept' = 'application/vnd.github+json'; 'Authorization' = ('Bearer ' + $tok) }
            $url = "https://api.github.com/repos/$HealRepo/contents/data/_vps/cleanup.json"
            Put-GhFile $url $b64 'vps safai report' $h
        } catch { Log ('Safai report (GitHub) error: ' + $_.Exception.Message) }
    } else { Log 'Safai: token nahi mila - report sirf helper.log me' }
}
function Check-SafaiCmd([string]$commit) {
    if (-not $commit -or $state['cmdc'] -eq $commit) { return }
    $raw = $null
    try {
        $raw = (Invoke-WebRequest -Uri ("https://raw.githubusercontent.com/$Repo/$commit/$CmdRepoPath") -Headers $Headers -UseBasicParsing -TimeoutSec 20).Content
    } catch {
        $code = 0; try { $code = [int]$_.Exception.Response.StatusCode } catch {}
        if ($code -eq 404) { $state['cmdc'] = $commit }       # command file hi nahi
        else { Log ('Safai command padh nahi paya: ' + $_.Exception.Message) }
        return
    }
    if ($raw -is [byte[]]) { $raw = [Text.Encoding]::UTF8.GetString($raw) }
    $state['cmdc'] = $commit
    $cmd = $null
    try { $cmd = ([string]$raw).TrimStart([char]0xFEFF) | ConvertFrom-Json } catch { Log 'Safai command JSON galat'; return }
    $cid = '' + $cmd.id
    if (-not $cid -or $state['clnId'] -eq $cid) { return }
    $state['clnId'] = $cid
    Save-State $state                                       # pehle likho - beech me atke to dobara na chale
    $tok = ''
    if (Test-Path -LiteralPath $HealCommon) { $tok = (Read-Text $HealCommon).Trim() }
    Run-Safai $cmd $tok
}

# ---------- v1.13: PURANE VERSION HATAO - GitHub vps-cmd/prune.json se ----------
#  mode "dry"    = sirf list (kuch nahi hatta) -> INVESTOR-ID data/_vps/prune.json
#  mode "delete" = sirf "files" me likhe naam, aur wahi jo abhi bhi purane hain
#                  aur kisi chart par nahi lage. Pakka delete NAHI: file
#                  C:\SamuVpsHelper\old-ea\<terminal>\ me chali jaati hai (wapas rakh sakte).
#  Sirf MQL5\Experts ki seedhi files (Advisors / Examples / Free Robots / baaki
#  folder nahi), sirf un EA ke naam jo is repo (vps-ea / copytrade-ea) me hain,
#  naam "<EA> v<version>...". Har EA ka sabse naya version kabhi nahi hatta.
$PruneRepoPath = 'vps-cmd/prune.json'
$PruneBak = Join-Path $Base 'old-ea'
$AutoKeep = 4                                # v1.14: har EA ke itne naye version har MT5 me (0 = auto band)
function Split-EaName([string]$file) {
    if ($file -notmatch '^(?<b>.+?) v(?<v>\d+(?:\.\d+)*)(?<r>[^\\/]*)\.(?<e>mq5|ex5)$') { return $null }
    $parts = @($matches['v'] -split '\.' | ForEach-Object { [int]$_ })
    $sortKey = ($parts + @(0, 0, 0, 0) | Select-Object -First 4 | ForEach-Object { $_.ToString('00000') }) -join '.'
    return [pscustomobject]@{ Key = ($matches['b'] + '|' + $matches['r']).ToLower(); Base = $matches['b']; Ver = $matches['v']; Sort = $sortKey; Stem = [IO.Path]::GetFileNameWithoutExtension($file); Ext = $matches['e'].ToLower() }
}
function Get-InUseEa($t) {
    # chart / profile files (.chr) me jo EA lage hain - unka naam (bina .ex5)
    $use = @{}
    $pd = Join-Path $t.Dir 'MQL5\Profiles'
    if (-not (Test-Path -LiteralPath $pd)) { return $use }
    foreach ($f in @(Get-ChildItem -LiteralPath $pd -Recurse -File -Filter '*.chr' -ErrorAction SilentlyContinue)) {
        $txt = ''
        try { $txt = Read-Text $f.FullName } catch { continue }
        foreach ($m in [regex]::Matches($txt, '(?is)<expert>(.*?)</expert>')) {
            $blk = $m.Groups[1].Value
            foreach ($mm in [regex]::Matches($blk, '(?im)^\s*(?:name|path)\s*=\s*(.+?)\s*$')) {
                $v = $mm.Groups[1].Value -replace '^.*[\\/]', ''
                $v = $v -replace '(?i)\.(ex5|mq5)$', ''   # v1.14: sirf .ex5/.mq5 hatao ("v11.21 - GRID" me '.21' extension nahi)
                if ($v) { $use[$v.ToLower()] = $true }
            }
        }
    }
    return $use
}
function Get-PrunePlan($terms, $repoKeys, [int]$keepN = 1) {
    if ($keepN -lt 1) { $keepN = 1 }
    $plan = @()
    foreach ($t in $terms) {
        $ed = Join-Path $t.Dir 'MQL5\Experts'
        if (-not (Test-Path -LiteralPath $ed)) { continue }
        $use = Get-InUseEa $t
        $groups = @{}
        foreach ($f in @(Get-ChildItem -LiteralPath $ed -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in @('.mq5', '.ex5') })) {
            $s = Split-EaName $f.Name
            if (-not $s -or -not $repoKeys.ContainsKey($s.Key)) { continue }
            if (-not $groups.ContainsKey($s.Key)) { $groups[$s.Key] = @() }
            $groups[$s.Key] += [pscustomobject]@{ File = $f.Name; Path = $f.FullName; KB = [int][math]::Ceiling($f.Length / 1KB); S = $s }
        }
        $old = @(); $keepUse = @(); $newest = @()
        foreach ($k in $groups.Keys) {
            $g = @($groups[$k])
            $tops = @($g | ForEach-Object { $_.S.Sort } | Sort-Object -Unique -Descending | Select-Object -First $keepN)
            foreach ($x in $g) {
                if ($tops -contains $x.S.Sort) { $newest += $x.File; continue }
                if ($use.ContainsKey($x.S.Stem.ToLower())) { $keepUse += $x.File; continue }
                $old += [pscustomobject]@{ File = $x.File; Path = $x.Path; KB = $x.KB }
            }
        }
        $plan += [pscustomobject]@{ T = $t; Old = @($old | Sort-Object File); InUse = @($keepUse | Sort-Object); Newest = @($newest | Sort-Object) }
    }
    return $plan
}
function Auto-KeepNewest($terms, $blobs) {
    # v1.14 (user: "jab 5va aayega tab pehla wala hata dena"): naya commit deploy ke baad har MT5 me
    # har EA ke sabse naye $AutoKeep version + chart par lage rakho, baaki old-ea me (pakka delete nahi)
    if ($AutoKeep -lt 1) { return }
    $repoKeys = @{}
    foreach ($b in @($blobs)) {
        $p = '' + $b.path
        if (@($DeployFolders | Where-Object { $p -like ($_ + '/*') }).Count -eq 0) { continue }
        $s = Split-EaName (Split-Path $p -Leaf); if ($s) { $repoKeys[$s.Key] = $true }
    }
    if ($repoKeys.Count -eq 0) { return }
    $plan = @(Get-PrunePlan $terms $repoKeys $AutoKeep)
    $pruned = @(); if ($state['pruned']) { $pruned = @($state['pruned']) }
    $tOut = @(); $nMoved = 0; $nFail = 0
    foreach ($p in $plan) {
        $moved = @(); $fail = @()
        foreach ($o in $p.Old) {
            try {
                $bd = Join-Path $PruneBak ($p.T.Name -replace '[\\/:*?"<>|]', '_')
                if (-not (Test-Path -LiteralPath $bd)) { New-Item -ItemType Directory -Path $bd -Force | Out-Null }
                Move-Item -LiteralPath $o.Path -Destination (Join-Path $bd $o.File) -Force
                $moved += $o.File; $nMoved++
                if ($pruned -notcontains $o.File) { $pruned += $o.File }
            } catch { $fail += ($o.File + ': ' + $_.Exception.Message); $nFail++ }
        }
        if ($moved.Count -or $fail.Count) { $tOut += [ordered]@{ name = [string]$p.T.Name; moved = @($moved); failed = @($fail); inUse = @($p.InUse) } }
    }
    if ($nMoved -eq 0 -and $nFail -eq 0) { return }
    $state['pruned'] = @($pruned); Save-State $state
    $msg = 'Auto 4 version: ' + $nMoved + ' purani file old-ea me' + $(if ($nFail) { ', ' + $nFail + ' nahi hati' } else { '' })
    Log $msg
    $tok = ''
    if (Test-Path -LiteralPath $HealCommon) { $tok = (Read-Text $HealCommon).Trim() }
    if (-not $tok) { return }
    try {
        $body = [ordered]@{ at = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'); helper = $HelperVer; id = 'auto'; mode = 'auto'; keep = $AutoKeep; moved = $nMoved; failed = $nFail; terms = @($tOut); msg = $msg } | ConvertTo-Json -Depth 6 -Compress
        $b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($body))
        $h = @{ 'User-Agent' = 'SamuVpsHelper'; 'Accept' = 'application/vnd.github+json'; 'Authorization' = ('Bearer ' + $tok) }
        Put-GhFile "https://api.github.com/repos/$HealRepo/contents/data/_vps/prune.json" $b64 'vps auto 4 version report' $h
    } catch { Log ('Auto 4 version report (GitHub) error: ' + $_.Exception.Message) }
}

# ---------- v1.20: EK BAAR KA RESTART (user ke kehne par) - GitHub vps-cmd/restart.json se ----------
#  {id, mode "restart"}: naya id = sirf ek baar. Pehle chalu MT5 (terminal64) ke path yaad,
#  phir Windows restart. Boot ke baad (aap RDP se login karo tab Helper chalta hai) wahi MT5
#  dobara kholta hai. Id restart se PEHLE yaad, isliye dobara kabhi nahi chalega.
$RestartRepoPath = 'vps-cmd/restart.json'
function Get-BootStr { try { return (Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ') } catch { return '' } }
function Send-RestartReport($body) {
    $tok = ''
    if (Test-Path -LiteralPath $HealCommon) { $tok = (Read-Text $HealCommon).Trim() }
    if (-not $tok) { return }
    try {
        $b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(($body | ConvertTo-Json -Depth 5 -Compress)))
        $h = @{ 'User-Agent' = 'SamuVpsHelper'; 'Accept' = 'application/vnd.github+json'; 'Authorization' = ('Bearer ' + $tok) }
        Put-GhFile "https://api.github.com/repos/$HealRepo/contents/data/_vps/restart.json" $b64 'vps restart report' $h
    } catch { Log ('Restart report (GitHub) error: ' + $_.Exception.Message) }
}
function Check-RestartReturn {
    if (-not $state['rsPending']) { return }
    $boot = Get-BootStr
    if (-not $boot -or $boot -eq ('' + $state['rsBoot'])) { return }      # abhi restart hua hi nahi
    $state['rsPending'] = $false; Save-State $state
    $started = @(); $already = @(); $fail = @()
    $running = @(); try { $running = @(Get-Process terminal64 -ErrorAction SilentlyContinue | ForEach-Object { try { '' + $_.Path } catch { '' } }) } catch {}
    foreach ($ap in @($state['rsApps'])) {
        $ap = '' + $ap
        if (-not $ap -or -not (Test-Path -LiteralPath $ap)) { if ($ap) { $fail += (Split-Path (Split-Path $ap -Parent) -Leaf) + ': file nahi mili' }; continue }
        $nm = Split-Path (Split-Path $ap -Parent) -Leaf
        if (@($running | Where-Object { $_ -and $_ -ieq $ap }).Count -gt 0) { $already += $nm; continue }
        try { Start-Process -FilePath $ap -WorkingDirectory (Split-Path $ap -Parent); $started += $nm; Start-Sleep -Seconds 8 }
        catch { $fail += ($nm + ': ' + $_.Exception.Message) }
    }
    $msg = 'Restart ke baad: ' + $started.Count + ' MT5 khole' + $(if ($already.Count) { ', ' + $already.Count + ' pehle se chalu' } else { '' }) + $(if ($fail.Count) { ', ' + $fail.Count + ' nahi khule' } else { '' })
    Log $msg
    Send-RestartReport ([ordered]@{ at = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'); helper = $HelperVer; id = ('' + $state['rsId']); stage = 'back'; boot = $boot; started = @($started); already = @($already); failed = @($fail); msg = $msg })
}
function Check-RestartCmd([string]$commit) {
    if (-not $commit -or $state['rsc'] -eq $commit) { return }
    $raw = $null
    try {
        $raw = (Invoke-WebRequest -Uri ("https://raw.githubusercontent.com/$Repo/$commit/$RestartRepoPath") -Headers $Headers -UseBasicParsing -TimeoutSec 20).Content
    } catch {
        $code = 0; try { $code = [int]$_.Exception.Response.StatusCode } catch {}
        if ($code -eq 404) { $state['rsc'] = $commit } else { Log ('Restart command padh nahi paya: ' + $_.Exception.Message) }
        return
    }
    if ($raw -is [byte[]]) { $raw = [Text.Encoding]::UTF8.GetString($raw) }
    $state['rsc'] = $commit
    $cmd = $null
    try { $cmd = ([string]$raw).TrimStart([char]0xFEFF) | ConvertFrom-Json } catch { Log 'Restart command JSON galat'; return }
    $cid = '' + $cmd.id
    if (-not $cid -or ('' + $cmd.mode).ToLower() -ne 'restart' -or $state['rsId'] -eq $cid) { return }
    # pehle yaad rakho (id + chalu MT5) - restart ke baad dobara na chale
    $apps = @(); try { $apps = @(Get-Process terminal64 -ErrorAction SilentlyContinue | ForEach-Object { try { '' + $_.Path } catch { '' } } | Where-Object { $_ } | Sort-Object -Unique) } catch {}
    $state['rsId'] = $cid; $state['rsApps'] = @($apps); $state['rsBoot'] = (Get-BootStr); $state['rsPending'] = $true
    Save-State $state
    $names = @($apps | ForEach-Object { Split-Path (Split-Path $_ -Parent) -Leaf })
    Log ('Restart (id ' + $cid + '): ' + $apps.Count + ' MT5 yaad - ' + ($names -join ', '))
    Send-RestartReport ([ordered]@{ at = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'); helper = $HelperVer; id = $cid; stage = 'restarting'; boot = $state['rsBoot']; mt5 = @($names); msg = 'VPS restart ho raha hai' })
    try {
        $p = Start-Process -FilePath "$env:SystemRoot\System32\shutdown.exe" -ArgumentList @('/r', '/f', '/t', '20', '/d', 'p:4:1', '/c', '"SamuVpsHelper: user ke kehne par restart"') -PassThru -WindowStyle Hidden -Wait
        if ($p.ExitCode -ne 0) { throw ('shutdown.exe exit ' + $p.ExitCode) }
        Log 'Restart: shutdown.exe chala - 20 sec me restart'
    } catch {
        $state['rsPending'] = $false; Save-State $state
        $em = '' + $_.Exception.Message
        Log ('Restart NAHI hua: ' + $em)
        Send-RestartReport ([ordered]@{ at = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'); helper = $HelperVer; id = $cid; stage = 'failed'; err = $em; msg = 'Restart nahi hua - provider panel se karo' })
    }
}

# ---------- v1.21: MT5 LOG SE TRADE LINES (sirf padhna) - GitHub vps-cmd/logs.json se ----------
#  {id, date "yyyyMMdd", match "BTCUSDm", from "HH:mm", to "HH:mm", journal true, experts true, max 600}
#  Har MT5 ke logs\<date>.log (Journal: deal / order) aur MQL5\Logs\<date>.log (EA ke sandesh) me se
#  sirf woh lines jo match + samay ke beech hon. Account number (5+ ank quote me / login) chhupa.
#  Nateeja INVESTOR-ID data/_vps/logs.json. Kuch nahi badalta.
$LogsRepoPath = 'vps-cmd/logs.json'
function Check-LogsCmd([string]$commit, $terms) {
    if (-not $commit -or $state['lgc'] -eq $commit) { return }
    $raw = $null
    try {
        $raw = (Invoke-WebRequest -Uri ("https://raw.githubusercontent.com/$Repo/$commit/$LogsRepoPath") -Headers $Headers -UseBasicParsing -TimeoutSec 20).Content
    } catch {
        $code = 0; try { $code = [int]$_.Exception.Response.StatusCode } catch {}
        if ($code -eq 404) { $state['lgc'] = $commit } else { Log ('Log command padh nahi paya: ' + $_.Exception.Message) }
        return
    }
    if ($raw -is [byte[]]) { $raw = [Text.Encoding]::UTF8.GetString($raw) }
    $state['lgc'] = $commit
    $cmd = $null
    try { $cmd = ([string]$raw).TrimStart([char]0xFEFF) | ConvertFrom-Json } catch { Log 'Log command JSON galat'; return }
    $cid = '' + $cmd.id
    if (-not $cid -or $state['lgId'] -eq $cid) { return }
    $state['lgId'] = $cid; Save-State $state
    $date = '' + $cmd.date; if ($date -notmatch '^\d{8}$') { $date = Get-Date -Format 'yyyyMMdd' }
    $match = '' + $cmd.match
    $from = '' + $cmd.from; $to = '' + $cmd.to
    $max = 600; if ($cmd.max) { $max = [Math]::Min(3000, [int]$cmd.max) }
    $doJ = $true; if ($null -ne $cmd.journal) { $doJ = [bool]$cmd.journal }
    $doE = $true; if ($null -ne $cmd.experts) { $doE = [bool]$cmd.experts }
    $out = @(); $total = 0
    foreach ($t in $terms) {
        $srcs = @()
        if ($doJ) { $srcs += ,@('journal', (Join-Path $t.Dir ('logs\' + $date + '.log'))) }
        if ($doE) { $srcs += ,@('experts', (Join-Path $t.Dir ('MQL5\Logs\' + $date + '.log'))) }
        foreach ($sx in $srcs) {
            if (-not (Test-Path -LiteralPath $sx[1])) { continue }
            $lines = @()
            try { $lines = @((Read-Text $sx[1]) -split "`r?`n") } catch { continue }
            $pick = @()
            foreach ($l in $lines) {
                if (-not $l.Trim()) { continue }
                if ($match -and $l.IndexOf($match, [StringComparison]::OrdinalIgnoreCase) -lt 0) { continue }
                if ($from -or $to) {
                    if ($l -match '\b(\d{2}:\d{2}):\d{2}') { $hm = $matches[1]; if (($from -and $hm -lt $from) -or ($to -and $hm -gt $to)) { continue } } else { continue }
                }
                $x = ($l -replace '\t', ' ').Trim()
                $x = $x -replace "'\d{5,}'", "'***'"
                if ($t.Login -and $t.Login.Length -ge 5) { $x = $x.Replace($t.Login, '***' + $t.Login.Substring($t.Login.Length - 3)) }
                if ($x.Length -gt 300) { $x = $x.Substring(0, 300) }
                $pick += $x
                if ($pick.Count -ge $max) { break }
            }
            if ($pick.Count) {
                $acc = ''; if ($t.Login -and $t.Login.Length -ge 3) { $acc = '***' + $t.Login.Substring($t.Login.Length - 3) }
                $out += [ordered]@{ term = [string]$t.Name; acc = $acc; server = [string]$t.Server; src = $sx[0]; lines = @($pick) }
                $total += $pick.Count
            }
        }
    }
    Log ('Log command (' + $cid + '): ' + $total + ' line')
    $tok = ''
    if (Test-Path -LiteralPath $HealCommon) { $tok = (Read-Text $HealCommon).Trim() }
    if (-not $tok) { return }
    try {
        $body = [ordered]@{ at = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'); helper = $HelperVer; id = $cid; date = $date; match = $match; from = $from; to = $to; vpsTz = ([TimeZoneInfo]::Local.BaseUtcOffset.TotalMinutes); total = $total; items = @($out) } | ConvertTo-Json -Depth 6 -Compress
        $b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($body))
        $h = @{ 'User-Agent' = 'SamuVpsHelper'; 'Accept' = 'application/vnd.github+json'; 'Authorization' = ('Bearer ' + $tok) }
        Put-GhFile "https://api.github.com/repos/$HealRepo/contents/data/_vps/logs.json" $b64 'vps log lines' $h
    } catch { Log ('Log report (GitHub) error: ' + $_.Exception.Message) }
}

function Check-PruneCmd([string]$commit, $terms, $blobs) {
    if (-not $commit -or $state['prc'] -eq $commit) { return }
    $raw = $null
    try {
        $raw = (Invoke-WebRequest -Uri ("https://raw.githubusercontent.com/$Repo/$commit/$PruneRepoPath") -Headers $Headers -UseBasicParsing -TimeoutSec 20).Content
    } catch {
        $code = 0; try { $code = [int]$_.Exception.Response.StatusCode } catch {}
        if ($code -eq 404) { $state['prc'] = $commit } else { Log ('Purane version command padh nahi paya: ' + $_.Exception.Message) }
        return
    }
    if ($raw -is [byte[]]) { $raw = [Text.Encoding]::UTF8.GetString($raw) }
    $state['prc'] = $commit
    $cmd = $null
    try { $cmd = ([string]$raw).TrimStart([char]0xFEFF) | ConvertFrom-Json } catch { Log 'Purane version command JSON galat'; return }
    $cid = '' + $cmd.id
    if (-not $cid -or $state['prId'] -eq $cid) { return }
    $state['prId'] = $cid
    Save-State $state
    $mode = 'dry'; if (('' + $cmd.mode).ToLower() -eq 'delete') { $mode = 'delete' }
    $keepN = 1; if ($cmd.keep) { $keepN = [int]$cmd.keep }
    # repo ke EA naam (vps-ea / copytrade-ea, koi bhi version)
    $repoKeys = @{}
    $names = @()
    if ($blobs) { $names = @($blobs | Where-Object { $p = $_.path; @($DeployFolders | Where-Object { $p -like ($_ + '/*') }).Count -gt 0 } | ForEach-Object { Split-Path $_.path -Leaf }) }
    else {
        try {
            $tree = Invoke-RestMethod -Uri ("https://api.github.com/repos/$Repo/git/trees/" + $commit + "?recursive=1") -Headers $Headers -UseBasicParsing -TimeoutSec 30
            $names = @($tree.tree | Where-Object { $_.type -eq 'blob' -and ($p = $_.path) -and (@($DeployFolders | Where-Object { $p -like ($_ + '/*') }).Count -gt 0) } | ForEach-Object { Split-Path $_.path -Leaf })
        } catch { Log ('Purane version: GitHub list nahi mili - ' + $_.Exception.Message); return }
    }
    foreach ($n in $names) { $s = Split-EaName $n; if ($s) { $repoKeys[$s.Key] = $true } }
    $allow = @{}
    foreach ($f in @($cmd.files)) { if ($f) { $allow[('' + $f).ToLower()] = $true } }
    $plan = @(Get-PrunePlan $terms $repoKeys $keepN)
    $pruned = @(); if ($state['pruned']) { $pruned = @($state['pruned']) }
    $tOut = @(); $nOld = 0; $kbOld = 0; $nMoved = 0; $nFail = 0
    foreach ($p in $plan) {
        $moved = @(); $fail = @()
        if ($mode -eq 'delete') {
            foreach ($o in $p.Old) {
                if (-not $allow.ContainsKey($o.File.ToLower())) { continue }
                try {
                    $bd = Join-Path $PruneBak ($p.T.Name -replace '[\\/:*?"<>|]', '_')
                    if (-not (Test-Path -LiteralPath $bd)) { New-Item -ItemType Directory -Path $bd -Force | Out-Null }
                    Move-Item -LiteralPath $o.Path -Destination (Join-Path $bd $o.File) -Force
                    $moved += $o.File; $nMoved++
                    if ($pruned -notcontains $o.File) { $pruned += $o.File }
                } catch { $fail += ($o.File + ': ' + $_.Exception.Message); $nFail++ }
            }
        }
        $left = @($p.Old | Where-Object { $moved -notcontains $_.File })
        $nOld += $left.Count; foreach ($o in $left) { $kbOld += $o.KB }
        $tOut += [ordered]@{ name = [string]$p.T.Name; run = [bool]$p.T.Run; old = @($left | ForEach-Object { [ordered]@{ f = $_.File; kb = $_.KB } }); inUse = @($p.InUse); newest = @($p.Newest); moved = @($moved); failed = @($fail) }
    }
    if ($mode -eq 'delete') { $state['pruned'] = @($pruned); Save-State $state }
    $msg = 'Purane version (' + $mode + '): ' + $nOld + ' purani file (~' + [math]::Round($kbOld / 1024, 1) + ' MB) bachi'
    if ($mode -eq 'delete') { $msg += ', ' + $nMoved + ' old-ea me hataayi' + $(if ($nFail) { ', ' + $nFail + ' nahi hati' } else { '' }) }
    Log $msg
    $tok = ''
    if (Test-Path -LiteralPath $HealCommon) { $tok = (Read-Text $HealCommon).Trim() }
    if (-not $tok) { Log 'Purane version: token nahi mila - report sirf helper.log me'; return }
    $body = [ordered]@{ at = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'); helper = $HelperVer; id = $cid; mode = $mode; totalOld = $nOld; totalOldKB = $kbOld; moved = $nMoved; failed = $nFail; terms = @($tOut); msg = $msg } | ConvertTo-Json -Depth 6 -Compress
    try {
        $b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($body))
        $h = @{ 'User-Agent' = 'SamuVpsHelper'; 'Accept' = 'application/vnd.github+json'; 'Authorization' = ('Bearer ' + $tok) }
        Put-GhFile "https://api.github.com/repos/$HealRepo/contents/data/_vps/prune.json" $b64 'vps purane version report' $h
    } catch { Log ('Purane version report (GitHub) error: ' + $_.Exception.Message) }
}

# ==================================================================
$state = Load-State
$ghErr = ''
$commit = ''
try {
    if (-not (Test-Path -LiteralPath $SrcDir)) { New-Item -ItemType Directory -Path $SrcDir -Force | Out-Null }
    if (-not (Test-Path -LiteralPath $Common)) { New-Item -ItemType Directory -Path $Common -Force | Out-Null }
    try {
        if ((Test-Path -LiteralPath $LogF) -and (Get-Item -LiteralPath $LogF).Length -gt 300KB) {
            $keep = Get-Content -LiteralPath $LogF -Tail 400
            Set-Content -LiteralPath $LogF -Value $keep -Encoding UTF8
        }
    } catch {}

    try { Check-RestartReturn } catch { Log ('Restart ke baad error: ' + $_.Exception.Message) }   # v1.20: restart ke baad MT5 wapas
    try { Repair-Scanner } catch { Log ('Scanner repair error: ' + $_.Exception.Message) }   # v1.04

    $terms = @(Get-Terminals)

    try { Heal-Tokens $terms; Save-State $state } catch { Log ('Token heal error: ' + $_.Exception.Message) }   # v1.05

    # ---- GitHub: naya commit? ----
    try {
        $h2 = @{ 'User-Agent' = 'SamuVpsHelper'; 'Accept' = 'application/vnd.github.sha' }
        $c = (Invoke-WebRequest -Uri ("https://api.github.com/repos/$Repo/commits/$Branch") -Headers $h2 -UseBasicParsing -TimeoutSec 30).Content
        if ($c -is [byte[]]) { $c = [Text.Encoding]::ASCII.GetString($c) }
        $commit = ([string]$c).Trim()
        if ($commit -notmatch '^[0-9a-f]{40}$') { $ghErr = 'GitHub ka jawab samajh nahi aaya'; $commit = '' }
    } catch { $ghErr = 'GitHub se jawab nahi: ' + $_.Exception.Message }

    # ---- v1.11: safai command (vps-cmd/cleanup.json) - deploy / compile se pehle, RAM khaali ho ----
    try { Check-SafaiCmd $commit; Save-State $state } catch { Log ('Safai error: ' + $_.Exception.Message) }
    # ---- v1.21: MT5 log se trade lines (vps-cmd/logs.json) - sirf padhna ----
    try { Check-LogsCmd $commit $terms } catch { Log ('Log command error: ' + $_.Exception.Message) }
    # ---- v1.20: ek baar ka restart (vps-cmd/restart.json) ----
    try { Check-RestartCmd $commit } catch { Log ('Restart error: ' + $_.Exception.Message) }
    # ---- v1.13: purane EA version (vps-cmd/prune.json) - pehle sirf list, hatana sirf aapki haan wali list ----
    try { Check-PruneCmd $commit $terms $null; Save-State $state } catch { Log ('Purane version error: ' + $_.Exception.Message) }

    # ---- v1.08: Copy Manager (har naye commit par; fail ho to agli baar dobara) ----
    if ($commit -and $state['cm'] -ne $commit) {
        try { if (Deploy-CopyManager $commit) { $state['cm'] = $commit; Save-State $state } }
        catch { Log ('Copy Manager deploy ERROR: ' + $_.Exception.Message) }
    }

    $termSig = ($terms | ForEach-Object { $_.Id }) -join ','
    $folderSig = $DeployFolders -join ','
    $need = $commit -and (($state['commit'] -ne $commit) -or ($state['terms'] -ne $termSig) -or ($state['folders'] -ne $folderSig) -or ($state['hv'] -ne $HelperVer))

    if ($need) {
        $tree = Invoke-RestMethod -Uri ("https://api.github.com/repos/$Repo/git/trees/" + $commit + "?recursive=1") -Headers $Headers -UseBasicParsing
        $blobs = @($tree.tree | Where-Object { $_.type -eq 'blob' })

        # ---- khud ka naya version ----
        $self = $blobs | Where-Object { $_.path -eq $SelfRepoPath } | Select-Object -First 1
        if ($self -and $state['self'] -ne $self.sha) {
            $tmp = Join-Path $Base 'SamuVpsHelper.new'
            Invoke-WebRequest -Uri ("https://raw.githubusercontent.com/$Repo/$commit/" + (Enc-Path $self.path)) -OutFile $tmp -Headers $Headers -UseBasicParsing
            $txt = [IO.File]::ReadAllText($tmp)
            if ($txt -match 'SamuSignal VPS Helper' -and $txt.Length -gt 2000) {
                if ($state['self']) {
                    Copy-Item -LiteralPath $tmp -Destination (Join-Path $Base 'SamuVpsHelper.ps1') -Force
                    Log 'Helper ka naya version aaya - agli baar se chalega'
                }
                $state['self'] = $self.sha
            }
            Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
        }

        # ---- v1.07: VPS scanner deploy (naya scanner.mjs turant + engine taaza) ----
        $scanBlob = $blobs | Where-Object { $_.path -eq 'vps-scanner/scanner.mjs' } | Select-Object -First 1
        if ($scanBlob -and (Test-Path -LiteralPath $ScanDir) -and ($state['scan'] -ne $scanBlob.sha)) {
            try {
                $sfile = Join-Path $ScanDir 'scanner.mjs'
                if (Fix-File ("https://raw.githubusercontent.com/$Repo/$commit/vps-scanner/scanner.mjs") $sfile 10000 @('VPS Scanner v', 'Promise.all([pMain')) {
                    $state['scan'] = $scanBlob.sha
                    Log 'Scanner deploy: naya scanner.mjs VPS par rakha'
                    $edir = Join-Path $ScanDir 'engine'
                    if (Test-Path -LiteralPath $edir) {
                        $vq = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
                        foreach ($e in $ScanEng) { [void](Fix-File ($ScanPages + $e + '?v=' + $vq) (Join-Path $edir $e) 300 @('export ')) }
                        Log 'Scanner deploy: engine files GitHub Pages se taaza'
                    }
                }
            } catch { Log ('Scanner deploy ERROR: ' + $_.Exception.Message) }
        }

        # ---- EA files ----
        $files = @($blobs | Where-Object {
            $p = $_.path
            (($p -like '*.mq5') -or ($p -like '*.ex5')) -and (@($DeployFolders | Where-Object { $p -like ($_ + '/*') }).Count -gt 0) })
        $allOk = $true
        foreach ($f in $files) {
            $name = Split-Path $f.path -Leaf
            if ($state['pruned'] -and (@($state['pruned']) -contains $name)) { continue }   # v1.13: aapne hataaya - dobara mat daalo
            $cache = Join-Path $SrcDir $name
            if ($state['src|' + $f.path] -ne $f.sha -or -not (Test-Path -LiteralPath $cache)) {
                try {
                    $tmp = $cache + '.tmp'
                    Invoke-WebRequest -Uri ("https://raw.githubusercontent.com/$Repo/$commit/" + (Enc-Path $f.path)) -OutFile $tmp -Headers $Headers -UseBasicParsing
                    Move-Item -LiteralPath $tmp -Destination $cache -Force
                    $state['src|' + $f.path] = $f.sha
                    Log ('GitHub se aaya: ' + $name)
                } catch {
                    $allOk = $false
                    $ghErr = 'Download nahi hua: ' + $name + ' - ' + $_.Exception.Message
                    Log $ghErr
                    continue
                }
            }
            $isEx5 = $name -like '*.ex5'
            foreach ($t in $terms) {
                $key = 'cmp|' + $t.Id + '|' + $name
                if ($isEx5) {
                    # bina source wala EA: sirf copy, compile nahi
                    $dst = Join-Path $t.Dir ('MQL5\Experts\' + $name)
                    if ($state[$key] -eq $f.sha -and (Test-Path -LiteralPath $dst)) { continue }
                    try {
                        Copy-Item -LiteralPath $cache -Destination $dst -Force
                        $r = [ordered]@{ ok = $true; ne = 0; nw = 0; at = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); msg = @('ex5 copy hui (compile ki zarurat nahi)') }
                        $state[$key] = $f.sha
                        Log ('EX5 copy OK: ' + $name + ' -> ' + $t.Name)
                    } catch {
                        $r = [ordered]@{ ok = $false; ne = 1; nw = 0; at = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); msg = @('ex5 copy nahi hui: ' + $_.Exception.Message) }
                        Log ('EX5 copy ERROR: ' + $name + ' -> ' + $t.Name + ' - ' + $_.Exception.Message)
                    }
                    $state['res|' + $t.Id + '|' + $name] = $r
                    Save-State $state
                    continue
                }
                $dst = Join-Path $t.Dir ('MQL5\Experts\' + $name)
                $ex5 = [IO.Path]::ChangeExtension($dst, '.ex5')
                if ($state[$key] -eq $f.sha -and (Test-Path -LiteralPath $ex5)) { continue }
                if ($state[$key] -eq ('fail:' + $f.sha)) { continue }      # isi version ka error pehle hi bata diya
                try {
                    Copy-Item -LiteralPath $cache -Destination $dst -Force
                    $r = Compile-File $t $dst
                } catch {
                    $r = [ordered]@{ ok = $false; ne = 1; nw = 0; at = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); msg = @('Helper: ' + $_.Exception.Message) }
                }
                $state['res|' + $t.Id + '|' + $name] = $r
                if ($r.ok) {
                    $state[$key] = $f.sha
                    Log ('Compile OK: ' + $name + ' -> ' + $t.Name + ' (' + $r.nw + ' warning)')
                } else {
                    $state[$key] = 'fail:' + $f.sha
                    Log ('Compile ERROR: ' + $name + ' -> ' + $t.Name + ' (' + $r.ne + ' error)')
                }
                Save-State $state
            }
        }
        # ---- v1.06: strategy JSON -> MQL5\Files ----
        $jfiles = @($blobs | Where-Object { ($_.path -like ($FilesFolder + '/*.json')) -and (($_.path.Substring($FilesFolder.Length + 1)) -notmatch '/') })
        foreach ($f in $jfiles) {
            $name = Split-Path $f.path -Leaf
            $cache = Join-Path $SrcDir ('files_' + $name)
            if ($state['src|' + $f.path] -ne $f.sha -or -not (Test-Path -LiteralPath $cache)) {
                try {
                    $tmp = $cache + '.tmp'
                    Invoke-WebRequest -Uri ("https://raw.githubusercontent.com/$Repo/$commit/" + (Enc-Path $f.path)) -OutFile $tmp -Headers $Headers -UseBasicParsing
                    $txt = [IO.File]::ReadAllText($tmp)
                    $null = $txt | ConvertFrom-Json
                    Move-Item -LiteralPath $tmp -Destination $cache -Force
                    $state['src|' + $f.path] = $f.sha
                    Log ('GitHub se aaya: ' + $name)
                } catch {
                    $allOk = $false
                    $ghErr = 'JSON nahi aaya / galat: ' + $name + ' - ' + $_.Exception.Message
                    Log $ghErr
                    Remove-Item -LiteralPath ($cache + '.tmp') -Force -ErrorAction SilentlyContinue
                    continue
                }
            }
            foreach ($t in $terms) {
                $key = 'json|' + $t.Id + '|' + $name
                $dst = Join-Path $t.Dir ('MQL5\Files\' + $name)
                if ($state[$key] -eq $f.sha -and (Test-Path -LiteralPath $dst)) { continue }
                try {
                    $fd = Join-Path $t.Dir 'MQL5\Files'
                    if (-not (Test-Path -LiteralPath $fd)) { New-Item -ItemType Directory -Path $fd -Force | Out-Null }
                    Copy-Item -LiteralPath $cache -Destination $dst -Force
                    $r = [ordered]@{ ok = $true; ne = 0; nw = 0; at = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); msg = @('JSON MQL5\Files me copy hui (EA chart se hata ke dobara lagao)') }
                    $state[$key] = $f.sha
                    Log ('JSON copy OK: ' + $name + ' -> ' + $t.Name)
                } catch {
                    $r = [ordered]@{ ok = $false; ne = 1; nw = 0; at = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); msg = @('JSON copy nahi hui: ' + $_.Exception.Message) }
                    Log ('JSON copy ERROR: ' + $name + ' -> ' + $t.Name + ' - ' + $_.Exception.Message)
                }
                $state['res|' + $t.Id + '|' + $name] = $r
                Save-State $state
            }
        }

        if ($allOk) { $state['commit'] = $commit }
        $state['terms'] = $termSig
        $state['folders'] = $folderSig
        if ($allOk) { $state['hv'] = $HelperVer }
        $state['files'] = @(@($files) + @($jfiles) | ForEach-Object { Split-Path $_.path -Leaf })
        Save-State $state
        # ---- v1.14: har EA ke sirf naye 4 version (chart wale bhi) - baaki old-ea ----
        try { Auto-KeepNewest @(Get-Terminals) $blobs } catch { Log ('Auto 4 version error: ' + $_.Exception.Message) }
    }
} catch {
    $ghErr = 'Helper error: ' + $_.Exception.Message
    Log $ghErr
}

# ---------- report ----------
try {
    $terms = @(Get-Terminals)
    $fileNames = @()
    if ($state['files']) { $fileNames = @($state['files']) }
    $today = Get-Date -Format 'yyyyMMdd'
    $tOut = @()
    foreach ($t in $terms) {
        $fl = @()
        foreach ($n in $fileNames) {
            $r = $state['res|' + $t.Id + '|' + $n]
            if ($null -eq $r) { continue }
            $fl += [ordered]@{ f = [string]$n; ok = [bool]$r.ok; ne = [int]$r.ne; nw = [int]$r.nw; at = [long]$r.at; msg = @($r.msg | ForEach-Object { '' + $_ }) }
        }
        $lg = @()
        $lf = Join-Path $t.Dir ('MQL5\Logs\' + $today + '.log')
        if (-not (Test-Path -LiteralPath $lf)) {
            $last = Get-ChildItem -LiteralPath (Join-Path $t.Dir 'MQL5\Logs') -Filter '*.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1
            if ($last) { $lf = $last.FullName }
        }
        if (Test-Path -LiteralPath $lf) {
            $lg = @((Read-Text $lf 49152) -split "`r?`n" | Where-Object { $_.Trim() -ne '' } | Select-Object -Last $LogTail | ForEach-Object {
                $s = ($_ -replace '\t', ' ').Trim()
                if ($s.Length -gt 200) { $s = $s.Substring(0, 200) }
                $s })
        }
        $tOut += [ordered]@{ id = $t.Id; name = $t.Name; login = $t.Login; server = $t.Server; run = [bool]$t.Run; files = @($fl); log = @($lg) }
    }
    $mem = $null
    try {
        $os = Get-CimInstance Win32_OperatingSystem
        $mem = [ordered]@{ tot = [math]::Round($os.TotalVisibleMemorySize / 1024); free = [math]::Round($os.FreePhysicalMemory / 1024) }
    } catch {}
    $short = ''
    if ($state['commit']) { $short = ([string]$state['commit']).Substring(0, 7) }
    $rep = [ordered]@{
        v = $HelperVer
        at = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
        host = $env:COMPUTERNAME
        commit = $short
        err = $ghErr
        mem = $mem
        terms = @($tOut)
        log = @(Get-Content -LiteralPath $LogF -Tail 15 -ErrorAction SilentlyContinue | ForEach-Object { '' + $_ })
    }
    $json = $rep | ConvertTo-Json -Depth 6 -Compress
    if ($json.Length -gt 200000) {                      # kabhi bhi badi na ho (Bridge har 2 sec padhta hai)
        foreach ($t in $tOut) { $t.log = @() }
        $rep.log = @('report badi thi - logs hataye')
        $json = $rep | ConvertTo-Json -Depth 6 -Compress
    }
    if ($json.Length -gt 200000) { $json = '{"v":"' + $HelperVer + '","at":' + $rep.at + ',"err":"report bahut badi - helper.log dekho"}' }
    $tmp = $OutF + '.tmp'
    [IO.File]::WriteAllText($tmp, $json, (New-Object Text.UTF8Encoding($false)))
    Move-Item -LiteralPath $tmp -Destination $OutF -Force
} catch {
    try { Add-Content -Path $LogF -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' Report error: ' + $_.Exception.Message) } catch {}
}

# ---------- v1.10: compile ka haal GitHub par (INVESTOR-ID data/_vps/compile.json) - Claude dekh sake ----------
try {
    $tok = ''
    if (Test-Path -LiteralPath $HealCommon) { $tok = (Read-Text $HealCommon).Trim() }
    if ($tok -and $tOut) {
        $cterms = @()
        foreach ($t in $tOut) {
            $all  = @($t.files | Sort-Object { [long]$_.at } -Descending)
            $pick = @($all | Where-Object { -not $_.ok }) + @($all | Where-Object { $_.ok } | Select-Object -First 12)
            $fo = @()
            foreach ($x in $pick) {
                $m = @()
                if (-not $x.ok) { $m = @($x.msg | Select-Object -First 8 | ForEach-Object { '' + $_ }) }
                $fo += [ordered]@{ f = [string]$x.f; ok = [bool]$x.ok; ne = [int]$x.ne; nw = [int]$x.nw; at = [long]$x.at; msg = @($m) }
            }
            $cterms += [ordered]@{ name = [string]$t.name; run = [bool]$t.run; files = @($fo) }
        }
        $core = [ordered]@{ helper = $HelperVer; commit = $short; err = $ghErr; terms = @($cterms) } | ConvertTo-Json -Depth 6 -Compress
        $sha1 = [Security.Cryptography.SHA1]::Create()
        $sig = [BitConverter]::ToString($sha1.ComputeHash([Text.Encoding]::UTF8.GetBytes($core))).Replace('-', '')
        $nowU = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
        if (($state['crep'] -ne $sig) -or (-not $state['crepAt']) -or (($nowU - [long]$state['crepAt']) -gt 1800)) {
            $hlog = @(Get-Content -LiteralPath $LogF -Tail 10 -ErrorAction SilentlyContinue | ForEach-Object { $s2 = '' + $_; if ($s2.Length -gt 200) { $s2 = $s2.Substring(0, 200) }; $s2 })
            $body = [ordered]@{ at = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'); helper = $HelperVer; commit = $short; err = $ghErr; terms = @($cterms); log = @($hlog) } | ConvertTo-Json -Depth 6 -Compress
            $b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($body))
            $h = @{ 'User-Agent' = 'SamuVpsHelper'; 'Accept' = 'application/vnd.github+json'; 'Authorization' = ('Bearer ' + $tok) }
            $url = "https://api.github.com/repos/$HealRepo/contents/data/_vps/compile.json"
            Put-GhFile $url $b64 'vps compile report' $h
            $state['crep'] = $sig; $state['crepAt'] = $nowU
            Save-State $state
        }
    }
} catch {
    try { Add-Content -Path $LogF -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' Compile report (GitHub) error: ' + $_.Exception.Message) } catch {}
}
# ---------- v1.15: PERSONAL FX S7 cycle record GitHub par (INVESTOR-ID data/_vps/s7cycles.csv) ----------
try {
    $tok = ''
    if (Test-Path -LiteralPath $HealCommon) { $tok = (Read-Text $HealCommon).Trim() }
    $cdir = Join-Path $TermRoot 'Common\Files'
    $cf = @(Get-ChildItem -LiteralPath $cdir -Filter 'PFX_S7Cycles_*.csv' -File -ErrorAction SilentlyContinue | Sort-Object Name)
    if ($tok -and $cf.Count -gt 0) {
        $hdr = ''; $rows = @()
        foreach ($f in $cf) {
            $acc = $f.BaseName -replace '^PFX_S7Cycles_', ''
            $mask = '***'; if ($acc.Length -gt 3) { $mask = '***' + $acc.Substring($acc.Length - 3) }
            $lines = @(Get-Content -LiteralPath $f.FullName -ErrorAction SilentlyContinue | ForEach-Object { ('' + $_).Trim() } | Where-Object { $_ -ne '' })
            if ($lines.Count -lt 1) { continue }
            if (-not $hdr) { $hdr = 'khata,' + $lines[0] }
            foreach ($l in @($lines | Select-Object -Skip 1)) { $rows += ($mask + ',' + $l) }
        }
        if ($hdr) {
            $rows = @($rows | Select-Object -Last 2000)
            $txt = (@($hdr) + $rows) -join "`n"
            $sha1b = [Security.Cryptography.SHA1]::Create()
            $sig2 = [BitConverter]::ToString($sha1b.ComputeHash([Text.Encoding]::UTF8.GetBytes($txt))).Replace('-', '')
            if ($state['s7rep'] -ne $sig2) {
                $b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($txt + "`n"))
                $h = @{ 'User-Agent' = 'SamuVpsHelper'; 'Accept' = 'application/vnd.github+json'; 'Authorization' = ('Bearer ' + $tok) }
                Put-GhFile "https://api.github.com/repos/$HealRepo/contents/data/_vps/s7cycles.csv" $b64 'vps S7 cycle record' $h
                $state['s7rep'] = $sig2
                Save-State $state
                Log ('S7 cycle record GitHub par: ' + $rows.Count + ' cycle')
            }
        }
    }
} catch {
    try { Add-Content -Path $LogF -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' S7 cycle record (GitHub) error: ' + $_.Exception.Message) } catch {}
}
$mtx.ReleaseMutex()
