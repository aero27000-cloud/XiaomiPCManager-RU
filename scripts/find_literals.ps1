$mainJs = "state\6.0.2.30\original\dist\static\js\main.js"
$content = [System.IO.File]::ReadAllText($mainJs, [System.Text.Encoding]::UTF8)

# Find all string literals containing unicode escapes \u[4-9][0-9a-fA-F]{3}
$regex = New-Object System.Text.RegularExpressions.Regex '(?:"((?:\\.|[^"\\])*)"|''((?:\\.|[^''\\])*)'')'
$matches = $regex.Matches($content)

$literals = @{}
foreach ($m in $matches) {
    $raw = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[2].Value }
    if ($raw -match '\\u[4-9a-fA-F][0-9a-fA-F]{3}') {
        $decoded = [System.Text.RegularExpressions.Regex]::Replace($raw, '\\u([0-9a-fA-F]{4})', {
            param($sub)
            [char][int]::Parse($sub.Groups[1].Value, [System.Globalization.NumberStyles]::HexNumber)
        })
        $literals[$decoded] = $true
    }
}

Write-Host "Total string literals containing Chinese escapes: $($literals.Count)"

$dictJson = [System.IO.File]::ReadAllText("translations\web-en.json", [System.Text.Encoding]::UTF8)
$dictObj = $dictJson | ConvertFrom-Json
$dictKeys = @{}
$dictObj.psobject.properties | ForEach-Object { $dictKeys[$_.Name] = $_.Value }

$missingLiterals = @()
foreach ($lit in $literals.Keys) {
    if (-not $dictKeys.ContainsKey($lit)) {
        if ($lit.Length -lt 150 -and $lit.Length -ge 2 -and $lit -notmatch '[\{\}\[\]\<\>\;\=\\\/]') {
            $missingLiterals += $lit
        }
    }
}

Write-Host "Missing UI string literals: $($missingLiterals.Count)"
$missingLiterals | Sort-Object Length -Descending | Out-File -FilePath "missing_ui_literals.txt" -Encoding UTF8
$missingLiterals | Sort-Object Length -Descending | Select-Object -First 25 | ForEach-Object {
    Write-Host "$_ (Len: $($_.Length))"
}
