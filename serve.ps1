param([switch]$Restarted, [int]$PreferPort = 0)

# A tiny web server for the log viewer. Windows PowerShell 5.1, nothing to install.
# It listens on this computer only (127.0.0.1), serves this folder read-only, and
# serves the real log at /live/events.jsonl, and pictures under C:\Projects\ at /image. It writes nothing anywhere.

# start-log-viewer.cmd runs this file in a loop. When this file changes, the running copy waits a moment, closes its
# port and exits with code 3 (plus 0 to 5 for which of the six ports it used); the same window then starts the new copy
# with -Restarted (do not open another browser window) and -PreferPort (the port the page is already using).

$ErrorActionPreference = 'Stop'
$root = [System.IO.Path]::GetFullPath($PSScriptRoot)
$rootWithSlash = $root.TrimEnd('\') + '\'

$newHome = 'C:\Projects\VelvetGalaxy\log\events.jsonl'
$midHome = 'C:\Projects\life-sim-log\events.jsonl'
$oldHome = 'C:\Projects\life-sim\tools\whats-running\events.jsonl'

# Which file to follow. Checked on every request, so the new home is picked up when it appears.
function Get-LogPath {
    $fromEnv = $env:WHATS_RUNNING_EVENTS_FILE
    if ($fromEnv -and $fromEnv.Trim()) { return $fromEnv.Trim() }
    if (Test-Path -LiteralPath $newHome -PathType Leaf) { return $newHome }
    if (Test-Path -LiteralPath $midHome -PathType Leaf) { return $midHome }
    if (Test-Path -LiteralPath $oldHome -PathType Leaf) { return $oldHome }
    return $null
}

# A "version stamp" of what this folder serves: file times plus where git's HEAD points.
# When it changes, the open page reloads itself (it polls /version).
function Get-FileStamp([string[]]$names) {
    $bits = @()
    foreach ($n in $names) {
        try { $bits += (Get-Item -LiteralPath (Join-Path $root $n) -ErrorAction Stop).LastWriteTimeUtc.Ticks } catch { $bits += 'none' }
    }
    return ($bits -join ',')
}
function Get-GitStamp {
    $head = ''
    $ref = ''
    try {
        $headPath = Join-Path $root '.git\HEAD'
        if (Test-Path -LiteralPath $headPath -PathType Leaf) {
            $head = (Get-Content -LiteralPath $headPath -Raw -ErrorAction Stop).Trim()
            if ($head.StartsWith('ref:')) {
                $refPath = Join-Path $root ('.git\' + $head.Substring(4).Trim().Replace('/', '\'))
                if (Test-Path -LiteralPath $refPath -PathType Leaf) { $ref = (Get-Content -LiteralPath $refPath -Raw -ErrorAction Stop).Trim() }
            }
        }
    } catch { }
    return ($head + ',' + $ref)
}
function Get-ServerStamp { return (Get-FileStamp @('serve.ps1')) }
function Get-VersionStamp { return ((Get-FileStamp @('serve.ps1', 'index.html')) + '|' + (Get-GitStamp)) }
$serverStampAtStart = Get-ServerStamp
$lastStampCheck = [DateTime]::UtcNow

# start-log-viewer.cmd cannot restart itself (cmd re-reads a batch file while it runs). So instead of restarting, say when
# it changed after the black window opened: /version reports it and the page tells the reader to start it once by hand.
$cmdPath = Join-Path $root 'start-log-viewer.cmd'
$windowOpenedAt = [DateTime]::UtcNow
try {
    $parentId = (Get-CimInstance -ClassName Win32_Process -Filter ("ProcessId=" + $PID) -ErrorAction Stop).ParentProcessId
    $windowOpenedAt = (Get-Process -Id $parentId -ErrorAction Stop).StartTime.ToUniversalTime()
} catch { }
function Test-CmdChanged {
    try { return ((Get-Item -LiteralPath $cmdPath -ErrorAction Stop).LastWriteTimeUtc -gt $windowOpenedAt.AddSeconds(2)) } catch { return $false }
}

$types = @{
    '.html' = 'text/html; charset=utf-8'
    '.js'   = 'text/javascript; charset=utf-8'
    '.mjs'  = 'text/javascript; charset=utf-8'
    '.css'  = 'text/css; charset=utf-8'
    '.json' = 'application/json; charset=utf-8'
    '.jsonl' = 'text/plain; charset=utf-8'
    '.md'   = 'text/plain; charset=utf-8'
    '.txt'  = 'text/plain; charset=utf-8'
    '.svg'  = 'image/svg+xml'
    '.png'  = 'image/png'
    '.jpg'  = 'image/jpeg'
    '.jpeg' = 'image/jpeg'
    '.gif'  = 'image/gif'
    '.ico'  = 'image/x-icon'
}

# Try to listen on one port. Returns the listener, or $null if the port is busy. Any other problem ends the program.
function Start-On([int]$candidate) {
    $try = New-Object System.Net.HttpListener
    $try.Prefixes.Add("http://127.0.0.1:$candidate/")
    try {
        $try.Start()
        return $try
    } catch {
        $try.Close()
        $startError = $_.Exception
        while ($null -ne $startError.InnerException -and $startError -isnot [System.Net.HttpListenerException]) { $startError = $startError.InnerException }
        # 183 and 32 are Windows' "address already in use" answers. Anything else is a different problem.
        $busy = ($startError -is [System.Net.HttpListenerException]) -and ($startError.ErrorCode -eq 183 -or $startError.ErrorCode -eq 32)
        if (-not $busy) {
            Write-Host ('Could not start the log viewer: ' + $startError.Message)
            exit 1
        }
        return $null
    }
}

# Find a free port, starting at 47801. After a self-restart the old copy's port may still be closing:
# keep trying the port it used for up to about 10 seconds, so the page that is open finds the viewer where it was.
$listener = $null
$port = 0
if ($PreferPort -ge 47801 -and $PreferPort -le 47806) {
    for ($attempt = 0; $attempt -lt 20 -and $null -eq $listener; $attempt++) {
        $listener = Start-On $PreferPort
        if ($null -eq $listener) { Start-Sleep -Milliseconds 500 }
    }
    if ($null -ne $listener) { $port = $PreferPort }
}
if ($null -eq $listener) {
    foreach ($candidate in 47801..47806) {
        $listener = Start-On $candidate
        if ($null -ne $listener) { $port = $candidate; break }
    }
}
if ($null -eq $listener) {
    Write-Host 'Could not start: ports 47801 to 47806 are all busy. Close other copies of the log viewer and try again.'
    exit 1
}

# Other websites must not be able to ask this server things: refuse cross-site asks.
function Test-SameSite($request) {
    $fetchSite = [string]$request.Headers['Sec-Fetch-Site']
    if ($fetchSite -and $fetchSite -ne 'same-origin' -and $fetchSite -ne 'none') { return $false }
    $originHeader = [string]$request.Headers['Origin']
    if ($originHeader -and $originHeader -ne "http://127.0.0.1:$port" -and $originHeader -ne "http://localhost:$port") { return $false }
    return $true
}

function Send-Bytes($context, [int]$status, [string]$contentType, [byte[]]$bytes, [bool]$headOnly) {
    $response = $context.Response
    $response.StatusCode = $status
    $response.ContentType = $contentType
    $response.Headers.Set('Cache-Control', 'no-store')
    $response.Headers.Set('X-Content-Type-Options', 'nosniff')
    $response.ContentLength64 = $bytes.Length
    if (-not $headOnly) { $response.OutputStream.Write($bytes, 0, $bytes.Length) }
    $response.OutputStream.Close()
}

function Send-Text($context, [int]$status, [string]$text, [bool]$headOnly) {
    Send-Bytes $context $status 'text/plain; charset=utf-8' ([System.Text.Encoding]::UTF8.GetBytes($text)) $headOnly
}

# The log as UTF-8 text, read so that the tools writing to it are never blocked.
function Read-LogBytes([string]$path) {
    $stream = New-Object System.IO.FileStream($path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, ([System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete))
    try {
        $buffer = New-Object byte[] ([int]$stream.Length)
        $got = 0
        while ($got -lt $buffer.Length) {
            $n = $stream.Read($buffer, $got, $buffer.Length - $got)
            if ($n -le 0) { break }
            $got += $n
        }
    } finally {
        $stream.Close()
    }
    $bytes = New-Object byte[] $got
    [System.Array]::Copy($buffer, $bytes, $got)
    # Windows tools sometimes write a byte-order mark or UTF-16. Hand the page plain UTF-8.
    if ($got -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) {
        return ,[System.Text.Encoding]::UTF8.GetBytes([System.Text.Encoding]::Unicode.GetString($bytes, 2, $got - 2))
    }
    if ($got -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        $trimmed = New-Object byte[] ($got - 3)
        [System.Array]::Copy($bytes, 3, $trimmed, 0, $got - 3)
        return ,$trimmed
    }
    return ,$bytes
}

# A file's bytes exactly as they are (for pictures), read so that the tools writing to it are never blocked.
function Read-RawBytes([string]$path) {
    $stream = New-Object System.IO.FileStream($path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, ([System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete))
    try {
        $buffer = New-Object byte[] ([int]$stream.Length)
        $got = 0
        while ($got -lt $buffer.Length) {
            $n = $stream.Read($buffer, $got, $buffer.Length - $got)
            if ($n -le 0) { break }
            $got += $n
        }
    } finally {
        $stream.Close()
    }
    if ($got -ne $buffer.Length) {
        $short = New-Object byte[] $got
        [System.Array]::Copy($buffer, $short, $got)
        return ,$short
    }
    return ,$buffer
}

function Handle-Request($context) {
    $request = $context.Request
    $headOnly = ($request.HttpMethod -eq 'HEAD')
    if ($request.HttpMethod -ne 'GET' -and -not $headOnly) {
        Send-Text $context 405 'Only reading is allowed here.' $false
        return
    }
    # Only answer to this computer's own address names (guards against other sites talking to this server).
    $hostName = [string]$request.Headers['Host']
    if ($hostName -ne "127.0.0.1:$port" -and $hostName -ne "localhost:$port") {
        Send-Text $context 403 'Not available.' $headOnly
        return
    }

    $path = [System.Uri]::UnescapeDataString($request.Url.AbsolutePath)

    if ($path -eq '/live/events.jsonl') {
        $logPath = Get-LogPath
        if ($null -eq $logPath) {
            Send-Text $context 404 ('No log file found yet. Looked for ' + $newHome + ', ' + $midHome + ' and ' + $oldHome + '.') $headOnly
            return
        }
        if (-not (Test-Path -LiteralPath $logPath -PathType Leaf)) {
            Send-Text $context 404 ('No log file found yet. Looked for ' + $logPath + '.') $headOnly
            return
        }
        try {
            $bytes = Read-LogBytes $logPath
        } catch {
            if (-not (Test-Path -LiteralPath $logPath -PathType Leaf)) {
                Send-Text $context 404 ('No log file found yet. Looked for ' + $logPath + '.') $headOnly
            } else {
                Send-Text $context 503 ('The log file exists but could not be read right now: ' + $logPath) $headOnly
            }
            return
        }
        Send-Bytes $context 200 'text/plain; charset=utf-8' $bytes $headOnly
        return
    }

    if ($path -eq '/version') {
        if (-not (Test-SameSite $request)) {
            Send-Text $context 403 'Not available.' $headOnly
            return
        }
        $info = [ordered]@{ stamp = (Get-VersionStamp); cmdChanged = (Test-CmdChanged) }
        Send-Bytes $context 200 'application/json; charset=utf-8' ([System.Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject $info -Compress))) $headOnly
        return
    }

    if ($path -eq '/image') {
        # A picture from the games folder, for the thumbnails. Only pictures, only under C:\Projects\, only if it exists.
        # Other websites must not be able to probe which pictures exist: refuse cross-site asks.
        if (-not (Test-SameSite $request)) {
            Send-Text $context 403 'Not available.' $headOnly
            return
        }
        $wanted = $request.QueryString['path']
        $imageTypes = @{ '.png' = 'image/png'; '.jpg' = 'image/jpeg'; '.jpeg' = 'image/jpeg'; '.webp' = 'image/webp'; '.gif' = 'image/gif' }
        $imageFull = $null
        if ($wanted -and -not $wanted.Contains([string][char]0)) {
            try { $imageFull = [System.IO.Path]::GetFullPath($wanted) } catch { $imageFull = $null }
        }
        if ($null -eq $imageFull) {
            Send-Text $context 404 'Not a usable picture path.' $headOnly
            return
        }
        if (-not $imageFull.StartsWith('C:\Projects\', [System.StringComparison]::OrdinalIgnoreCase)) {
            Send-Text $context 404 'Only pictures under C:\Projects\ are served.' $headOnly
            return
        }
        $imageExt = [System.IO.Path]::GetExtension($imageFull).ToLowerInvariant()
        if (-not $imageTypes.ContainsKey($imageExt)) {
            Send-Text $context 404 'Only png, jpg, jpeg, webp and gif pictures are served.' $headOnly
            return
        }
        if (-not (Test-Path -LiteralPath $imageFull -PathType Leaf)) {
            Send-Text $context 404 'That picture is not there.' $headOnly
            return
        }
        # No junctions or symlinks: the file and every folder from C:\Projects down to it must be plain.
        $linked = $false
        try {
            $p = $imageFull
            while ($p.Length -gt 'C:\Projects'.Length -and $p.StartsWith('C:\Projects\', [System.StringComparison]::OrdinalIgnoreCase)) {
                if (((Get-Item -LiteralPath $p -Force).Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) { $linked = $true; break }
                $p = [System.IO.Path]::GetDirectoryName($p)
                if ($null -eq $p) { break }
            }
        } catch { $linked = $true }
        if ($linked) {
            Send-Text $context 403 'Not available.' $headOnly
            return
        }
        if ((New-Object System.IO.FileInfo($imageFull)).Length -gt 20MB) {
            Send-Text $context 413 'That picture is too large.' $headOnly
            return
        }
        try {
            $imageBytes = Read-RawBytes $imageFull
        } catch {
            Send-Text $context 404 'That picture could not be read.' $headOnly
            return
        }
        $response = $context.Response
        $response.StatusCode = 200
        $response.ContentType = $imageTypes[$imageExt]
        $response.Headers.Set('Cache-Control', 'no-store')
        $response.Headers.Set('X-Content-Type-Options', 'nosniff')
        $response.ContentLength64 = $imageBytes.Length
        if (-not $headOnly) { $response.OutputStream.Write($imageBytes, 0, $imageBytes.Length) }
        $response.OutputStream.Close()
        return
    }

    if ($path -eq '/') { $path = '/index.html' }
    if ($path.Contains('\') -or $path.Contains([string][char]0)) {
        Send-Text $context 404 'Not found.' $headOnly
        return
    }
    $parts = $path.Split('/') | Where-Object { $_ -ne '' }
    foreach ($part in $parts) {
        # No climbing out of the folder, and nothing hidden such as .git.
        if ($part -eq '..' -or $part.StartsWith('.')) {
            Send-Text $context 404 'Not found.' $headOnly
            return
        }
    }
    $full = [System.IO.Path]::GetFullPath((Join-Path $root ($parts -join '\')))
    if (-not $full.StartsWith($rootWithSlash, [System.StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $full -PathType Leaf)) {
        Send-Text $context 404 'Not found.' $headOnly
        return
    }
    $ext = [System.IO.Path]::GetExtension($full).ToLowerInvariant()
    $type = 'application/octet-stream'
    if ($types.ContainsKey($ext)) { $type = $types[$ext] }
    Send-Bytes $context 200 $type ([System.IO.File]::ReadAllBytes($full)) $headOnly
}

$followed = Get-LogPath
$followedWords = 'not found yet. Looking in C:\Projects\VelvetGalaxy\log'
if ($followed) { $followedWords = $followed }
Write-Host "Log viewer: http://127.0.0.1:$port/"
Write-Host "Following: $followedWords"
Write-Host 'Close this window to stop the log viewer.'

# Open the viewer as its own app window (no tabs, no address bar): Microsoft Edge first, then Chrome, then the ordinary browser.
$viewerUrl = "http://127.0.0.1:$port/#log"
$pf86 = ${env:ProgramFiles(x86)}
$candidates = @()
foreach ($base in @($pf86, $env:ProgramFiles)) {
    if ($base) { $candidates += (Join-Path $base 'Microsoft\Edge\Application\msedge.exe') }
}
foreach ($base in @($pf86, $env:ProgramFiles)) {
    if ($base) { $candidates += (Join-Path $base 'Google\Chrome\Application\chrome.exe') }
}
# Each attempt has its own try/catch, so a failure moves on to the next option.
$opened = $false
if ($Restarted) { $opened = $true }   # after a self-restart the page already open reconnects by itself
foreach ($candidate in $candidates) {
    if ($opened) { break }
    try {
        if (Test-Path -LiteralPath $candidate -PathType Leaf) {
            Start-Process -FilePath $candidate -ArgumentList ('--app=' + $viewerUrl) -ErrorAction Stop
            $opened = $true
        }
    } catch { $opened = $false }
}
if (-not $opened) {
    try { Start-Process $viewerUrl -ErrorAction Stop; $opened = $true } catch { $opened = $false }
}

try {
    while ($listener.IsListening) {
        # Waiting in short turns keeps Ctrl+C working.
        $pending = $listener.BeginGetContext($null, $null)
        $restartNow = $false
        while (-not $pending.AsyncWaitHandle.WaitOne(500)) {
            # About every 5 seconds: did an update change the server itself?
            if (([DateTime]::UtcNow - $lastStampCheck).TotalSeconds -ge 5) {
                $lastStampCheck = [DateTime]::UtcNow
                if ((Get-ServerStamp) -ne $serverStampAtStart) { $restartNow = $true; break }
            }
        }
        if ($restartNow) {
            # Let the pull finish writing, free the port, and step aside: start-log-viewer.cmd starts the new copy in this window.
            Start-Sleep -Seconds 2
            $listener.Close()
            exit (3 + $port - 47801)
        }
        $context = $listener.EndGetContext($pending)
        try {
            Handle-Request $context
        } catch {
            try { $context.Response.Abort() } catch { }
        }
    }
} finally {
    try { $listener.Close() } catch { }
}
