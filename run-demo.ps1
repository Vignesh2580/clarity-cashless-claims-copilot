$ErrorActionPreference = "Stop"
$baseUrl = "http://127.0.0.1:8765"
$serverPath = Join-Path $PSScriptRoot "server.ps1"
. (Join-Path $PSScriptRoot "load-env.ps1")
if ([string]::IsNullOrWhiteSpace($env:CLARITY_AI_MODEL)) {
    $env:CLARITY_AI_MODEL = "qwen2.5:3b"
}

$useOpenAi = $env:CLARITY_AI_PROVIDER -eq "openai" -or (
    -not [string]::IsNullOrWhiteSpace($env:OPENAI_API_KEY) -and
    $env:CLARITY_OPENAI_ALLOW_DOCUMENTS -eq "true"
)
if (-not $useOpenAi) {
    $ollama = Get-Command "ollama.exe" -ErrorAction SilentlyContinue
    if (-not $ollama) { $ollama = Get-Command "ollama" -ErrorAction SilentlyContinue }
    if ($ollama) {
        try {
            Invoke-RestMethod -Uri "http://127.0.0.1:11434/api/tags" -TimeoutSec 2 | Out-Null
        }
        catch {
            Start-Process -FilePath $ollama.Source -ArgumentList "serve" -WindowStyle Hidden | Out-Null
            $ollamaReady = $false
            for ($attempt = 0; $attempt -lt 20; $attempt++) {
                Start-Sleep -Milliseconds 500
                try {
                    Invoke-RestMethod -Uri "http://127.0.0.1:11434/api/tags" -TimeoutSec 2 | Out-Null
                    $ollamaReady = $true
                    break
                }
                catch {}
            }
            if (-not $ollamaReady) {
                Write-Warning "Ollama did not start. The app will use local parsing and deterministic rules."
            }
        }
    }
}

try {
    Invoke-RestMethod -Uri "$baseUrl/api/health" -TimeoutSec 2 | Out-Null
}
catch {
    $powershellExe = Join-Path $PSHOME "powershell.exe"
    $arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$serverPath`""
    Start-Process -FilePath $powershellExe -ArgumentList $arguments -WindowStyle Normal | Out-Null

    $ready = $false
    for ($attempt = 0; $attempt -lt 30; $attempt++) {
        Start-Sleep -Milliseconds 500
        try {
            Invoke-RestMethod -Uri "$baseUrl/api/health" -TimeoutSec 2 | Out-Null
            $ready = $true
            break
        }
        catch {}
    }
    if (-not $ready) {
        throw "The local server did not start. Check the PowerShell server window for the error."
    }
}

Start-Process $baseUrl
Write-Host "Clarity is open at $baseUrl. Close the server PowerShell window to stop it." -ForegroundColor Green
