param(
    [Parameter(Mandatory = $true)][string]$InputXml,
    [Parameter(Mandatory = $true)][string]$OutputXml,
    [Parameter(Mandatory = $true)][string]$TranslationPath
)

$ErrorActionPreference = 'Stop'
foreach ($path in $InputXml, $TranslationPath) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required file not found: $path" }
}

$translationRows = Get-Content -LiteralPath $TranslationPath -Raw -Encoding UTF8 | ConvertFrom-Json
$dictionary = @{}
foreach ($row in @($translationRows | ForEach-Object { $_ })) {
    $dictionary[[string]$row.Source] = [string]$row.Translation
}

$xmlContent = [IO.File]::ReadAllText($InputXml, [Text.Encoding]::UTF8)
[xml]$doc = $xmlContent

$changed = 0
foreach ($node in $doc.SelectNodes('//*[@text]')) {
    $val = $node.GetAttribute('text')
    if ($dictionary.ContainsKey($val)) {
        $node.SetAttribute('text', $dictionary[$val])
        $changed++
    }
}
foreach ($node in $doc.SelectNodes('//*[@description]')) {
    $val = $node.GetAttribute('description')
    if ($dictionary.ContainsKey($val)) {
        $node.SetAttribute('description', $dictionary[$val])
        $changed++
    }
}

New-Item -ItemType Directory -Path (Split-Path -Parent $OutputXml) -Force | Out-Null
$settings = New-Object Xml.XmlWriterSettings
$settings.Encoding = New-Object Text.UTF8Encoding($false)
$settings.Indent = $true
$writer = [Xml.XmlWriter]::Create($OutputXml, $settings)
$doc.WriteTo($writer)
$writer.Close()

Write-Output "XML patch: $changed attribute(s) translated in $(Split-Path -Leaf $OutputXml)"
