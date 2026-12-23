param(
    [string]$AppDirectory
)

$repoRoot = Split-Path -Parent $PSScriptRoot

if (-not $AppDirectory) {
    $base = 'C:\Program Files\MI\XiaomiPCManager'
    $candidates = @(Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue |
        Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'XiaomiPcManager.exe') } |
        Sort-Object Name -Descending)
    if ($candidates.Count -gt 0) {
        $AppDirectory = $candidates[0].FullName
    }
}

$mainJs = $null
if ($AppDirectory) {
    $target = Join-Path $AppDirectory "dist\static\js\main.js"
    if (Test-Path $target) { $mainJs = $target }
}

if (-not $mainJs) {
    # Fallback to local state backup
    $stateMain = Get-ChildItem -Path (Join-Path $repoRoot "state") -Filter "main.js" -Recurse -File -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($stateMain) { $mainJs = $stateMain.FullName }
}

if (-not $mainJs -or -not (Test-Path $mainJs)) {
    Write-Error "Could not locate main.js in installed application or state backup."
    exit 1
}

Write-Host "Scanning main bundle: $mainJs"
$content = [System.IO.File]::ReadAllText($mainJs, [System.Text.Encoding]::UTF8)

# Regex decode \u escapes
$decoded = [System.Text.RegularExpressions.Regex]::Replace($content, '\\u([0-9a-fA-F]{4})', {
    param($m)
    [char][int]::Parse($m.Groups[1].Value, [System.Globalization.NumberStyles]::HexNumber)
})

$matches = [System.Text.RegularExpressions.Regex]::Matches($decoded, '[\u4e00-\u9fff\u3400-\u4dbf]{2,}')
$uniqueChinese = @{}
foreach ($m in $matches) {
    $uniqueChinese[$m.Value] = $true
}

# Check manager_ddf.json if present
if ($AppDirectory) {
    $ddf = Join-Path $AppDirectory "Assets\Actions\manager_ddf.json"
    if (Test-Path $ddf) {
        $ddfContent = [System.IO.File]::ReadAllText($ddf, [System.Text.Encoding]::UTF8)
        $ddfMatches = [System.Text.RegularExpressions.Regex]::Matches($ddfContent, '[\u4e00-\u9fff\u3400-\u4dbf]{2,}')
        foreach ($m in $ddfMatches) {
            $uniqueChinese[$m.Value] = $true
        }
    }
}

$dictPath = Join-Path $repoRoot "translations\web-en.json"
$dictJson = [System.IO.File]::ReadAllText($dictPath, [System.Text.Encoding]::UTF8)
$dictObj = $dictJson | ConvertFrom-Json
$dictKeys = @{}
$dictObj.psobject.properties | ForEach-Object { $dictKeys[$_.Name] = $_.Value }

$missing = @()
foreach ($k in $uniqueChinese.Keys) {
    if (-not $dictKeys.ContainsKey($k)) {
        $missing += $k
    }
}

$outputFile = Join-Path $repoRoot "missing_chinese_all.txt"
$missing | Sort-Object Length -Descending | Out-File -FilePath $outputFile -Encoding UTF8

Write-Host ""
Write-Host "================ Scan Results ================"
Write-Host "Total unique Chinese strings found: $($uniqueChinese.Count)"
Write-Host "Total strings in web-en.json:        $($dictKeys.Count)"
Write-Host "Untranslated strings remaining:     $($missing.Count)"
Write-Host "Output written to: $outputFile"
Write-Host "=============================================="
