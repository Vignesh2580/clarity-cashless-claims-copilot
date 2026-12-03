$envFile = Join-Path $PSScriptRoot ".env"
if (Test-Path -LiteralPath $envFile -PathType Leaf) {

$allowedNames = @(
    "OPENAI_API_KEY",
    "CLARITY_AI_PROVIDER",
    "CLARITY_OPENAI_MODEL",
    "CLARITY_OPENAI_ALLOW_DOCUMENTS",
    "CLARITY_AI_MODEL",
    "CLARITY_PORT"
)
$lineNumber = 0
foreach ($line in Get-Content -LiteralPath $envFile) {
    $lineNumber++
    $trimmed = ([string]$line).Trim()
    if ([string]::IsNullOrWhiteSpace($trimmed) -or $trimmed.StartsWith("#")) { continue }
    if ($trimmed -notmatch "^(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$") {
        throw ".env line $lineNumber must be a NAME=VALUE assignment or a comment."
    }
    $name = $matches[1]
    if ($allowedNames -notcontains $name) {
        throw ".env line $lineNumber uses unsupported setting '$name'."
    }
    $value = $matches[2].Trim()
    if ($value.Length -ge 2 -and (($value.StartsWith('"') -and $value.EndsWith('"')) -or ($value.StartsWith("'") -and $value.EndsWith("'")))) {
        $value = $value.Substring(1, $value.Length - 2)
    }
    elseif ($value.StartsWith('"') -or $value.StartsWith("'")) {
        throw ".env line $lineNumber has unmatched quotes."
    }
    if ($name -eq "CLARITY_AI_PROVIDER" -and $value -notin @("openai", "ollama")) {
        throw ".env line $lineNumber must set CLARITY_AI_PROVIDER to openai or ollama."
    }
    if ($name -eq "CLARITY_OPENAI_ALLOW_DOCUMENTS" -and $value -notin @("true", "false")) {
        throw ".env line $lineNumber must set CLARITY_OPENAI_ALLOW_DOCUMENTS to true or false."
    }
    [Environment]::SetEnvironmentVariable($name, $value, "Process")
}
}
