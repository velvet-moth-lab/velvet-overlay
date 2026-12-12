# Makes (or remakes) the "Velvet Log" shortcut, with the sparkle icon, on the Desktop and in the Start menu.
# Safe to run again: it overwrites the same two files and never makes a second copy. Windows PowerShell 5.1.
#   powershell -NoProfile -ExecutionPolicy Bypass -File make-shortcut.ps1
# It starts start-log-viewer.cmd in a minimized window. It changes nothing but those two .lnk files.

$ErrorActionPreference = 'Stop'
$here = [System.IO.Path]::GetFullPath($PSScriptRoot)
$target = Join-Path $here 'start-log-viewer.cmd'
$icon = Join-Path $here 'icons\velvet-log.ico'

foreach ($needed in $target, $icon) {
    if (-not (Test-Path -LiteralPath $needed -PathType Leaf)) {
        Write-Host "Could not make the shortcut: $needed is missing."
        exit 1
    }
}

# GetFolderPath gives the real Desktop, including when OneDrive has moved it.
$places = @(
    @{ name = 'Desktop'; folder = [Environment]::GetFolderPath('Desktop') },
    @{ name = 'Start menu'; folder = [Environment]::GetFolderPath('Programs') }
)
$shell = New-Object -ComObject WScript.Shell
$failed = $false
foreach ($place in $places) {
    $path = Join-Path $place.folder 'Velvet Log.lnk'
    try {
        $link = $shell.CreateShortcut($path)
        $link.TargetPath = $target
        $link.WorkingDirectory = $here
        $link.WindowStyle = 7
        $link.IconLocation = "$icon,0"
        $link.Description = 'Velvet Log: what has happened to your work'
        $link.Save()
        Write-Host "$($place.name): $path"
    } catch {
        $failed = $true
        Write-Host "$($place.name): could not make the shortcut ($($_.Exception.Message))"
    }
}
if ($failed) { exit 1 }
Write-Host 'Done. If an old icon still shows, restart Explorer or wait a moment; Windows caches icons.'
