# A tiny web server for the log viewer. Windows PowerShell 5.1, nothing to install.
# It listens on this computer only (127.0.0.1), serves this folder read-only, and
# serves the real log at /live/events.jsonl, and pictures under C:\Projects\ at /image. It writes nothing anywhere.

$ErrorActionPreference = 'Stop'
$root = [System.IO.Path]::GetFullPath($PSScriptRoot)
$rootWithSlash = $root.TrimEnd('\') + '\'

$newHome = 'C:\Projects\life-sim-log\events.jsonl'
$oldHome = 'C:\Projects\life-sim\tools\whats-running\events.jsonl'

# Which file to follow. Checked on every request, so the new home is picked up when it appears.
function Get-LogPath {
    $fromEnv = $env:WHATS_RUNNING_EVENTS_FILE
    if ($fromEnv -and $fromEnv.Trim()) { return $fromEnv.Trim() }
    if (Test-Path -LiteralPath $newHome -PathType Leaf) { return $newHome }
    if (Test-Path -LiteralPath $oldHome -PathType Leaf) { return $oldHome }
    return $null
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

# Find a free port, starting at 47801.
$listener = $null
$port = 0
foreach ($candidate in 47801..47806) {
    $try = New-Object System.Net.HttpListener
    $try.Prefixes.Add("http://127.0.0.1:$candidate/")
    try {
        $try.Start()
        $listener = $try
        $port = $candidate
        break
    } catch {
        $try.Close()
        $startError = $_.Exception
        while ($null -ne $startError.InnerException -and $startError -isnot [System.Net.HttpListenerException]) { $startError = $startError.InnerException }
        # 183 and 32 are Windows' "address already in use" answers. Anything else is a different problem.
        $busy = ($startError -is [System.Net.HttpListenerException]) -and ($startError.ErrorCode -eq 183 -or $startError.ErrorCode -eq 32)
        if (-not $busy) {
            Write-Host ('Could not start the log viewer: ' + $startError.Message)
            Write-Host 'Press any key to close this window.'
            try { [void][System.Console]::ReadKey($true) } catch { Start-Sleep -Seconds 30 }
            exit 1
        }
    }
}
if ($null -eq $listener) {
    Write-Host 'Could not start: ports 47801 to 47806 are all busy. Close other copies of the log viewer and try again.'
    exit 1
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
            Send-Text $context 404 ('No log file found yet. Looked for ' + $newHome + ' and ' + $oldHome + '.') $headOnly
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

    if ($path -eq '/image') {
        # A picture from the games folder, for the thumbnails. Only pictures, only under C:\Projects\, only if it exists.
        # Other websites must not be able to probe which pictures exist: refuse cross-site asks.
        $fetchSite = [string]$request.Headers['Sec-Fetch-Site']
        if ($fetchSite -and $fetchSite -ne 'same-origin' -and $fetchSite -ne 'none') {
            Send-Text $context 403 'Not available.' $headOnly
            return
        }
        $originHeader = [string]$request.Headers['Origin']
        if ($originHeader -and $originHeader -ne "http://127.0.0.1:$port" -and $originHeader -ne "http://localhost:$port") {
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
$followedWords = 'not found yet. Looking in C:\Projects\life-sim-log'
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
        while (-not $pending.AsyncWaitHandle.WaitOne(500)) { }
        $context = $listener.EndGetContext($pending)
        try {
            Handle-Request $context
        } catch {
            try { $context.Response.Abort() } catch { }
        }
    }
} finally {
    $listener.Close()
}
