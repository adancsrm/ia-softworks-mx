param(
    [int]$HashLength = 12
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot

$stylesPath = Join-Path $repoRoot "styles.css"
$scriptPath = Join-Path $repoRoot "script.js"

if (-not (Test-Path $stylesPath)) {
    throw "No se encontró styles.css en $repoRoot"
}

if (-not (Test-Path $scriptPath)) {
    throw "No se encontró script.js en $repoRoot"
}

function Get-AssetVersion {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $hash = (Get-FileHash -Path $Path -Algorithm SHA256).Hash.ToLowerInvariant()

    return $hash.Substring(0, $HashLength)
}

$stylesVersion = Get-AssetVersion -Path $stylesPath
$scriptVersion = Get-AssetVersion -Path $scriptPath

Write-Host ""
Write-Host "Versiones calculadas:"
Write-Host "  styles.css -> $stylesVersion"
Write-Host "  script.js  -> $scriptVersion"
Write-Host ""

$trackedHtmlFiles = @(
    git -C $repoRoot ls-files "*.html"
)

if ($LASTEXITCODE -ne 0) {
    throw "No fue posible obtener los HTML rastreados por Git."
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$changedFiles = 0

foreach ($relativePath in $trackedHtmlFiles) {
    $fullPath = Join-Path $repoRoot $relativePath

    if (-not (Test-Path $fullPath)) {
        continue
    }

    $original = [System.IO.File]::ReadAllText($fullPath)

    $updated = $original

    $updated = [regex]::Replace(
        $updated,
        'styles\.css\?v=[A-Za-z0-9._-]+',
        "styles.css?v=$stylesVersion"
    )

    $updated = [regex]::Replace(
        $updated,
        'script\.js\?v=[A-Za-z0-9._-]+',
        "script.js?v=$scriptVersion"
    )

    if ($updated -ne $original) {
        [System.IO.File]::WriteAllText(
            $fullPath,
            $updated,
            $utf8NoBom
        )

        Write-Host "Actualizado: $relativePath"
        $changedFiles++
    }
}

Write-Host ""
Write-Host "Resultado:"
Write-Host "  HTML modificados: $changedFiles"
Write-Host "  CSS version:       $stylesVersion"
Write-Host "  JS version:        $scriptVersion"
Write-Host ""
