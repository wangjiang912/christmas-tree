# Local static server for the Christmas tree page.
# Called by "start-windows.bat". Uses only Windows built-in PowerShell.
# ASCII only on purpose: Windows PowerShell 5.1 reads BOM-less files as ANSI,
# and non-ASCII strings get mangled into parse errors.

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot

$mime = @{
    '.html' = 'text/html; charset=utf-8'
    '.htm'  = 'text/html; charset=utf-8'
    '.js'   = 'text/javascript; charset=utf-8'
    '.css'  = 'text/css; charset=utf-8'
    '.png'  = 'image/png'
    '.jpg'  = 'image/jpeg'
    '.jpeg' = 'image/jpeg'
    '.gif'  = 'image/gif'
    '.svg'  = 'image/svg+xml'
    '.json' = 'application/json; charset=utf-8'
    '.ico'  = 'image/x-icon'
    '.wasm' = 'application/wasm'
    '.task' = 'application/octet-stream'
    '.data' = 'application/octet-stream'
}

function Find-FreePort {
    param([int[]]$Candidates)
    foreach ($p in $Candidates) {
        $probe = $null
        try {
            $probe = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $p)
            $probe.Start()
            $probe.Stop()
            return $p
        } catch {
            if ($probe) { try { $probe.Stop() } catch {} }
        }
    }
    return 0
}

$port = Find-FreePort -Candidates @(8123, 8124, 8125, 8126, 8127, 8128)
if ($port -eq 0) {
    Write-Host ""
    Write-Host "  Ports 8123-8128 are all in use." -ForegroundColor Red
    Write-Host "  Open index.html directly instead (no camera, mouse still works)." -ForegroundColor DarkGray
    exit 1
}

$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $port)
try {
    $listener.Start()
} catch {
    Write-Host ""
    Write-Host "  Cannot listen on port $port : $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

$url = "http://localhost:$port/"
Write-Host ""
Write-Host "  Christmas tree is running:  $url" -ForegroundColor Yellow
Write-Host "  Camera permission works on localhost. Keep this window open." -ForegroundColor DarkGray
Write-Host "  Close this window to stop the server." -ForegroundColor DarkGray
Write-Host ""

try { Start-Process $url } catch {
    Write-Host "  Could not open the browser automatically. Paste this into Edge: $url" -ForegroundColor Yellow
}

$nl = [char]13 + [char]10

while ($true) {
    $client = $listener.AcceptTcpClient()
    try {
        $stream = $client.GetStream()
        $stream.ReadTimeout = 3000
        $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII)

        $requestLine = $reader.ReadLine()
        if ([string]::IsNullOrEmpty($requestLine)) { $client.Close(); continue }

        while ($true) {
            $line = $reader.ReadLine()
            if ([string]::IsNullOrEmpty($line)) { break }
        }

        $parts = $requestLine.Split(' ')
        $target = $parts[1]
        $rel = $target.Split('?')[0].TrimStart('/')
        if ([string]::IsNullOrEmpty($rel)) { $rel = 'index.html' }
        $rel = [System.Uri]::UnescapeDataString($rel) -replace '/', '\'
        $file = Join-Path $root $rel

        if (Test-Path -LiteralPath $file -PathType Leaf) {
            $bytes = [System.IO.File]::ReadAllBytes($file)
            $ext = [System.IO.Path]::GetExtension($file).ToLower()
            $type = $mime[$ext]
            if (-not $type) { $type = 'application/octet-stream' }
            $head = 'HTTP/1.1 200 OK' + $nl +
                    'Content-Type: ' + $type + $nl +
                    'Content-Length: ' + $bytes.Length + $nl +
                    'Cache-Control: no-store' + $nl +
                    'Connection: close' + $nl + $nl
            $hb = [System.Text.Encoding]::ASCII.GetBytes($head)
            $stream.Write($hb, 0, $hb.Length)
            $stream.Write($bytes, 0, $bytes.Length)
            $stream.Flush()
        } else {
            $body = [System.Text.Encoding]::UTF8.GetBytes('not found')
            $head = 'HTTP/1.1 404 Not Found' + $nl +
                    'Content-Type: text/plain; charset=utf-8' + $nl +
                    'Content-Length: ' + $body.Length + $nl +
                    'Connection: close' + $nl + $nl
            $hb = [System.Text.Encoding]::ASCII.GetBytes($head)
            $stream.Write($hb, 0, $hb.Length)
            $stream.Write($body, 0, $body.Length)
            $stream.Flush()
        }
    } catch {
        # one bad connection must not kill the loop
    } finally {
        $client.Close()
    }
}
