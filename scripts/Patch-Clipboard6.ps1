# Russian localization for the 6.0.x XiaomiClipboard.dll (tray clipboard app):
#  - XiaomiClipboard.Properties.Resources.resources (tooltip / window strings) - rebuilt
#  - compiled XAML (BAML) strings inside XiaomiClipboard.g.resources
#  - hard-coded Chinese ldstr literals (data type / source labels)
param(
    [Parameter(Mandatory = $true)][string]$InputAssembly,
    [Parameter(Mandatory = $true)][string]$OutputAssembly,
    [Parameter(Mandatory = $true)][string]$TranslationPath,
    [Parameter(Mandatory = $true)][string]$CecilPath
)

$ErrorActionPreference = 'Stop'
foreach ($path in $InputAssembly, $TranslationPath, $CecilPath) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required file not found: $path" }
}
Add-Type -Path (Join-Path $PSScriptRoot 'BamlRuHelper.cs')

$translation = Get-Content -LiteralPath $TranslationPath -Raw -Encoding UTF8 | ConvertFrom-Json
$resourceMap = @{}
foreach ($property in $translation.resources.PSObject.Properties) {
    $resourceMap[[string]$property.Name] = $property.Value
}
$ilMap = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
$ilCounts = New-Object 'System.Collections.Generic.Dictionary[string,int]' ([StringComparer]::Ordinal)
foreach ($property in $translation.il.PSObject.Properties) {
    $ilMap[[string]$property.Name] = [string]$property.Value
    $ilCounts[[string]$property.Name] = 0
}
$bamlEntries = @($translation.baml)

function Get-ResourceBytes($resource) {
    $stream = $resource.GetResourceStream()
    $memory = New-Object IO.MemoryStream
    $stream.CopyTo($memory)
    $stream.Dispose()
    $bytes = $memory.ToArray()
    $memory.Dispose()
    return ,$bytes
}

function Replace-EmbeddedResource($assembly, $resource, [byte[]]$newBytes) {
    $index = $assembly.MainModule.Resources.IndexOf($resource)
    $replacement = New-Object Mono.Cecil.EmbeddedResource -ArgumentList @($resource.Name, $resource.Attributes, $newBytes)
    $assembly.MainModule.Resources[$index] = $replacement
}

[void][Reflection.Assembly]::LoadFrom($CecilPath)
$resolver = New-Object Mono.Cecil.DefaultAssemblyResolver
$resolver.AddSearchDirectory((Split-Path -Parent $InputAssembly))
$readerParameters = New-Object Mono.Cecil.ReaderParameters
$readerParameters.AssemblyResolver = $resolver
$readerParameters.InMemory = $true
$assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly($InputAssembly, $readerParameters)
try {
    if ($assembly.Name.Name -ne 'XiaomiClipboard') { throw "Unsupported clipboard assembly: $($assembly.Name.Name)" }

    # --- 1. plain resource strings (tooltip, window captions, counters) ---
    $resName = 'XiaomiClipboard.Properties.Resources.resources'
    $resource = $assembly.MainModule.Resources | Where-Object { $_.Name -eq $resName } | Select-Object -First 1
    if (-not $resource) { throw "Embedded resource not found: $resName" }
    $bytes = Get-ResourceBytes $resource
    $reader = New-Object Resources.ResourceReader((New-Object IO.MemoryStream(,$bytes)))
    $outStream = New-Object IO.MemoryStream
    $writer = New-Object Resources.ResourceWriter($outStream)
    $patched = 0; $skipped = New-Object 'Collections.Generic.List[string]'
    try {
        $enumerator = $reader.GetEnumerator()
        while ($enumerator.MoveNext()) {
            $key = [string]$enumerator.Key
            $value = $enumerator.Value
            if ($resourceMap.ContainsKey($key)) {
                $entry = $resourceMap[$key]
                if ($value -is [string] -and [string]$value -ceq [string]$entry.source) {
                    $writer.AddResource($key, [string]$entry.value)
                    $patched += 1
                } else {
                    [void]$skipped.Add($key)
                    $writer.AddResource($key, $value)
                }
            } else {
                $writer.AddResource($key, $value)
            }
        }
        $writer.Generate()
        $newBytes = $outStream.ToArray()
    } finally {
        $writer.Dispose(); $outStream.Dispose(); $reader.Dispose()
    }
    Replace-EmbeddedResource $assembly $resource $newBytes
    if ($skipped.Count -gt 0) { Write-Output ("WARN: clipboard resources with changed source text kept as-is: " + ($skipped -join ', ')) }
    Write-Output "Clipboard resources translated: $patched"

    # --- 2. BAML strings inside XiaomiClipboard.g.resources ---
    $gresName = 'XiaomiClipboard.g.resources'
    $gres = $assembly.MainModule.Resources | Where-Object { $_.Name -eq $gresName } | Select-Object -First 1
    $bamlPatched = 0
    if ($gres -and $bamlEntries.Count -gt 0) {
        $gbytes = Get-ResourceBytes $gres
        $greader = New-Object Resources.ResourceReader((New-Object IO.MemoryStream(,$gbytes)))
        $gout = New-Object IO.MemoryStream
        $gwriter = New-Object Resources.ResourceWriter($gout)
        try {
            $gen = $greader.GetEnumerator()
            while ($gen.MoveNext()) {
                $key = [string]$gen.Key
                $value = $gen.Value
                if ($value -is [System.IO.Stream]) {
                    $em = New-Object IO.MemoryStream
                    $value.CopyTo($em)
                    $eb = $em.ToArray()
                    $em.Dispose()
                    $reps = @($bamlEntries | Where-Object { $_.Entry -eq $key })
                    if ($reps.Count -gt 0) {
                        $froms = [string[]]@($reps | ForEach-Object { [string]$_.From })
                        $tos = [string[]]@($reps | ForEach-Object { [string]$_.To })
                        $count = 0
                        $eb = [XpmBamlRu]::ReplaceAll($eb, $froms, $tos, [ref]$count)
                        $bamlPatched += $count
                        Write-Host ("Clipboard BAML {0}: {1} string(s) replaced" -f $key, $count)
                    }
                    $gwriter.AddResource($key, (New-Object IO.MemoryStream(,$eb)))
                } elseif ($value -is [string]) {
                    $gwriter.AddResource($key, $value)
                } elseif ($value -is [byte[]]) {
                    $gwriter.AddResource($key, [byte[]]$value)
                } else {
                    $gwriter.AddResource($key, $value)
                }
            }
            $gwriter.Generate()
            $gNew = $gout.ToArray()
        } finally {
            $gwriter.Dispose(); $gout.Dispose(); $greader.Dispose()
        }
        Replace-EmbeddedResource $assembly $gres $gNew
    } else { Write-Output 'WARN: XiaomiClipboard.g.resources not found; clipboard XAML stays as-is.' }

    # --- 3. ldstr literals (content type / source labels) ---
    $ilPatched = 0
    $typeStack = New-Object 'Collections.Generic.Stack[Mono.Cecil.TypeDefinition]'
    foreach ($type in $assembly.MainModule.Types) { $typeStack.Push($type) }
    while ($typeStack.Count -gt 0) {
        $type = $typeStack.Pop()
        foreach ($nested in $type.NestedTypes) { $typeStack.Push($nested) }
        foreach ($method in $type.Methods) {
            if (-not $method.HasBody) { continue }
            foreach ($instruction in $method.Body.Instructions) {
                if ($instruction.OpCode.Code -ne [Mono.Cecil.Cil.Code]::Ldstr) { continue }
                $source = $instruction.Operand
                if ($source -isnot [string]) { continue }
                $ru = $null
                if ($ilMap.TryGetValue([string]$source, [ref]$ru)) {
                    $instruction.Operand = $ru
                    $ilCounts[[string]$source] += 1
                    $ilPatched += 1
                }
            }
        }
    }
    $missing = @($ilCounts.GetEnumerator() | Where-Object { $_.Value -eq 0 } | ForEach-Object { $_.Key })
    if ($missing.Count -gt 0) { Write-Output ("WARN: clipboard IL strings not found: " + ($missing -join ' | ')) }
    Write-Output "Clipboard IL literals translated: $ilPatched"

    New-Item -ItemType Directory -Path (Split-Path -Parent $OutputAssembly) -Force | Out-Null
    $assembly.Write($OutputAssembly)
} finally {
    $assembly.Dispose()
    $resolver.Dispose()
}

# --- verification: re-read output and check the tray tooltip ---
$check = [Mono.Cecil.AssemblyDefinition]::ReadAssembly($OutputAssembly)
try {
    $r = $check.MainModule.Resources | Where-Object { $_.Name -eq $resName } | Select-Object -First 1
    $s = $r.GetResourceStream(); $m = New-Object IO.MemoryStream; $s.CopyTo($m); $s.Dispose()
    $arr = $m.ToArray()
    $rr = New-Object Resources.ResourceReader((New-Object IO.MemoryStream(,$arr)))
    $tip = ''
    $en = $rr.GetEnumerator()
    while ($en.MoveNext()) { if ([string]$en.Key -eq 'TipNoData') { $tip = [string]$en.Value } }
    $rr.Dispose()
    $hasCjk = $tip -match '[\u3400-\u9fff]'
    if (-not $tip -or $hasCjk) { throw "Clipboard verification failed: TipNoData=[$tip]" }
    Write-Output "Verified clipboard tooltip: $tip"
} finally { $check.Dispose() }
Write-Output "Clipboard localization written: $OutputAssembly (resources=$patched, baml=$bamlPatched, il=$ilPatched)"
