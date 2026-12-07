$port = 8765
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$dataDir = Join-Path $root "data"
if (-not (Test-Path $dataDir)) {
    New-Item -ItemType Directory -Force -Path $dataDir | Out-Null
}
$accountsFile = Join-Path $root "accounts_db.json"
$legacyAccountsFile = Join-Path $dataDir "accounts.json"
$storeFile = Join-Path $dataDir "cafe_db.json"

if (-not (Test-Path $accountsFile) -and (Test-Path $legacyAccountsFile)) {
    Copy-Item -Path $legacyAccountsFile -Destination $accountsFile -Force
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")
$listener.Start()
Write-Host "HenryBrew POS + Accounts DB server listening at http://localhost:$port/"

$mimeTypes = @{
    ".html"        = "text/html; charset=utf-8"
    ".svg"         = "image/svg+xml"
    ".jpg"         = "image/jpeg"
    ".jpeg"        = "image/jpeg"
    ".png"         = "image/png"
    ".webmanifest" = "application/manifest+json; charset=utf-8"
    ".json"        = "application/json; charset=utf-8"
    ".css"         = "text/css; charset=utf-8"
    ".js"          = "application/javascript; charset=utf-8"
}

function Send-JsonResponse($ctx, [string]$jsonText, [int]$status = 200) {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($jsonText)
    $ctx.Response.Headers["Cache-Control"] = "no-store, no-cache, must-revalidate"
    $ctx.Response.ContentType = "application/json; charset=utf-8"
    $ctx.Response.StatusCode = $status
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
}

function Read-RequestBody($ctx) {
    $reader = New-Object System.IO.StreamReader($ctx.Request.InputStream, [System.Text.Encoding]::UTF8)
    $body = $reader.ReadToEnd()
    $reader.Close()
    return $body
}

try {
    while ($listener.IsListening) {
        $ctx = $listener.GetContext()
        try {
            $reqPath = $ctx.Request.Url.AbsolutePath.TrimStart('/')
            $method = $ctx.Request.HttpMethod.ToUpperInvariant()

            if ($reqPath -eq "api/accounts") {
                if ($method -eq "GET") {
                    $txt = if (Test-Path $accountsFile) { [System.IO.File]::ReadAllText($accountsFile, [System.Text.Encoding]::UTF8) } else { "[]" }
                    Send-JsonResponse $ctx $txt 200
                } elseif ($method -eq "POST") {
                    $body = Read-RequestBody $ctx
                    try {
                        $null = $body | ConvertFrom-Json
                    } catch {
                        Send-JsonResponse $ctx '{"error":"Invalid JSON"}' 400
                        continue
                    }
                    [System.IO.File]::WriteAllText($accountsFile, $body, [System.Text.Encoding]::UTF8)
                    [System.IO.File]::WriteAllText($legacyAccountsFile, $body, [System.Text.Encoding]::UTF8)
                    Write-Host "[DB] Updated accounts_db.json"
                    Send-JsonResponse $ctx '{"ok":true}' 200
                } else {
                    Send-JsonResponse $ctx '{"error":"Method not allowed"}' 405
                }
                continue
            }

            if ($reqPath -eq "api/register" -and $method -eq "POST") {
                $body = Read-RequestBody $ctx
                $newAcc = $body | ConvertFrom-Json
                $curList = @()
                if (Test-Path $accountsFile) {
                    $rawTxt = [System.IO.File]::ReadAllText($accountsFile, [System.Text.Encoding]::UTF8)
                    $parsed = $rawTxt | ConvertFrom-Json
                    if ($parsed -is [System.Array]) { $curList = @($parsed) } elseif ($parsed) { $curList = @($parsed) }
                }
                $uname = ([string]$newAcc.username).Trim().ToLower()
                $filtered = @($curList | Where-Object { ([string]$_.username).ToLower() -ne $uname })
                $filtered += $newAcc
                $jsonOut = ConvertTo-Json -InputObject @($filtered) -Depth 5
                [System.IO.File]::WriteAllText($accountsFile, $jsonOut, [System.Text.Encoding]::UTF8)
                [System.IO.File]::WriteAllText($legacyAccountsFile, $jsonOut, [System.Text.Encoding]::UTF8)
                Write-Host "[DB] Registered user @$uname into accounts_db.json"
                Send-JsonResponse $ctx $jsonOut 200
                continue
            }

            if ($reqPath -eq "api/store") {
                if ($method -eq "GET") {
                    $txt = if (Test-Path $storeFile) { [System.IO.File]::ReadAllText($storeFile, [System.Text.Encoding]::UTF8) } else { "{}" }
                    Send-JsonResponse $ctx $txt 200
                } elseif ($method -eq "POST") {
                    $body = Read-RequestBody $ctx
                    try {
                        $null = $body | ConvertFrom-Json
                    } catch {
                        Send-JsonResponse $ctx '{"error":"Invalid JSON"}' 400
                        continue
                    }
                    [System.IO.File]::WriteAllText($storeFile, $body, [System.Text.Encoding]::UTF8)
                    Send-JsonResponse $ctx '{"ok":true}' 200
                } else {
                    Send-JsonResponse $ctx '{"error":"Method not allowed"}' 405
                }
                continue
            }

            if ([string]::IsNullOrEmpty($reqPath)) { $reqPath = "index.html" }
            $safeName = [System.IO.Path]::GetFileName($reqPath)
            if ($safeName -in @("accounts_db.json", "server.ps1", "cafe_db.json", "accounts.json")) {
                Send-JsonResponse $ctx '{"error":"Forbidden"}' 403
                continue
            }
            $filePath = Join-Path $root $safeName
            if (Test-Path $filePath -PathType Leaf) {
                $ext = [System.IO.Path]::GetExtension($filePath).ToLowerInvariant()
                $bytes = [System.IO.File]::ReadAllBytes($filePath)
                $ctx.Response.Headers["Cache-Control"] = "no-store, no-cache, must-revalidate"
                $ctx.Response.ContentType = if ($mimeTypes.ContainsKey($ext)) { $mimeTypes[$ext] } else { "application/octet-stream" }
                $ctx.Response.StatusCode = 200
                $ctx.Response.ContentLength64 = $bytes.Length
                $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
            } else {
                $ctx.Response.StatusCode = 404
            }
        } catch {
            Write-Host "[ERR] $_"
        } finally {
            try { $ctx.Response.OutputStream.Close() } catch {}
        }
    }
} finally {
    $listener.Stop()
}
