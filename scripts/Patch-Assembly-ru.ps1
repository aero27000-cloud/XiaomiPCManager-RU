# Adapted from yoursAnthony/XiaomiPCManager-Locale-Patch (MIT) - see THIRD_PARTY_NOTICES.md
# Changes: the update-dialog replacement is pattern-based (any <ShowUpdateWindow*> closure
# loading _updateChangeLogs) instead of a fixed compiler-generated closure index, and a
# missing pattern degrades to a warning so other patches still install on newer builds.
param(
    [Parameter(Mandatory = $true)][string]$InputAssembly,
    [Parameter(Mandatory = $true)][string]$OutputAssembly,
    [Parameter(Mandatory = $true)][string]$CecilPath,
    [Parameter(Mandatory = $true)][string]$UpdateMessage,
    [string]$AppDirectory,
    [string]$IlDictionary,
    [string]$BamlDictionary
)

$ErrorActionPreference = 'Stop'
foreach ($path in $InputAssembly, $CecilPath) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required file not found: $path" }
}
$repoRoot = Split-Path -Parent $PSScriptRoot
if (-not $IlDictionary) { $IlDictionary = Join-Path $repoRoot 'translations\il-ru.json' }
if (-not $BamlDictionary) { $BamlDictionary = Join-Path $repoRoot 'translations\baml-ru.json' }
Add-Type -Path (Join-Path $PSScriptRoot 'BamlRuHelper.cs')

# Replaces translations of hard-coded Chinese literals in the compiled XAML (BAML)
# streams stored inside the embedded .g.resources of the WPF 6.x main assembly.
function Invoke-BamlPatch($assembly, $entries) {
    $resource = $assembly.MainModule.Resources | Where-Object { $_.Name -eq 'XiaomiPCManager.g.resources' } | Select-Object -First 1
    if (-not $resource) { Write-Output 'WARN: XiaomiPCManager.g.resources not found; compiled XAML stays as-is.'; return 0 }
    $sourceStream = $resource.GetResourceStream()
    $memory = New-Object IO.MemoryStream
    $sourceStream.CopyTo($memory)
    $sourceStream.Dispose()
    $bytes = $memory.ToArray()
    $memory.Dispose()
    $reader = New-Object Resources.ResourceReader((New-Object IO.MemoryStream(,$bytes)))
    $outputStream = New-Object IO.MemoryStream
    $writer = New-Object Resources.ResourceWriter($outputStream)
    $total = 0
    try {
        $enumerator = $reader.GetEnumerator()
        while ($enumerator.MoveNext()) {
            $key = [string]$enumerator.Key
            $value = $enumerator.Value
            if ($value -is [System.IO.Stream]) {
                $entryStream = $value
                $entryMemory = New-Object IO.MemoryStream
                $entryStream.CopyTo($entryMemory)
                $entryBytes = $entryMemory.ToArray()
                $entryMemory.Dispose()
                $reps = @($entries | Where-Object { $_.Entry -eq $key })
                if ($reps.Count -gt 0 -and $key -like '*.baml') {
                    $froms = [string[]]@($reps | ForEach-Object { [string]$_.From })
                    $tos = [string[]]@($reps | ForEach-Object { [string]$_.To })
                    $count = 0
                    $entryBytes = [XpmBamlRu]::ReplaceAll($entryBytes, $froms, $tos, [ref]$count)
                    $total += $count
                    Write-Host ("BAML {0}: {1} string(s) replaced" -f $key, $count)
                }
                $writer.AddResource($key, (New-Object IO.MemoryStream(,$entryBytes)))
            } elseif ($value -is [string]) {
                $writer.AddResource($key, $value)
            } elseif ($value -is [byte[]]) {
                $writer.AddResource($key, [byte[]]$value)
            } else {
                $writer.AddResource($key, $value)
            }
        }
        $writer.Generate()
        $newBytes = $outputStream.ToArray()
    } finally {
        $writer.Dispose()
        $outputStream.Dispose()
        $reader.Dispose()
    }
    $index = $assembly.MainModule.Resources.IndexOf($resource)
    $replacement = New-Object Mono.Cecil.EmbeddedResource -ArgumentList @($resource.Name, $resource.Attributes, [byte[]]$newBytes)
    $assembly.MainModule.Resources[$index] = $replacement
    return $total
}

[void][Reflection.Assembly]::LoadFrom($CecilPath)
$resolver = New-Object Mono.Cecil.DefaultAssemblyResolver
$resolver.AddSearchDirectory((Split-Path -Parent $InputAssembly))
if ($AppDirectory -and (Test-Path -LiteralPath $AppDirectory)) {
    $resolver.AddSearchDirectory($AppDirectory)
}
$reader = New-Object Mono.Cecil.ReaderParameters
$reader.AssemblyResolver = $resolver
$reader.InMemory = $true
$assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly($InputAssembly, $reader)
try {
    $isWpf6 = $assembly.MainModule.GetType('XiaomiPCManager2.App') -ne $null
    $program = if ($isWpf6) {
        $assembly.MainModule.GetType('XiaomiPCManager2.App')
    } else {
        $assembly.MainModule.GetType('XiaomiPcManager.Program')
    }
    $main = $null
    if ($program) {
        $main = $program.Methods | Where-Object { $_.Name -match 'Main|OnStartup' } | Select-Object -First 1
    }
    if (-not $main -or -not $main.HasBody) { throw 'Main entry method was not found in App/Program.' }
    if ($main.Body.Instructions | Where-Object { $_.Operand -and $_.Operand.Name -eq 'SetThreadUILanguage' }) {
        throw 'The input assembly is already patched.'
    }

    $kernel32 = $assembly.MainModule.ModuleReferences | Where-Object { $_.Name -ieq 'kernel32.dll' } | Select-Object -First 1
    if (-not $kernel32) {
        $kernel32 = New-Object Mono.Cecil.ModuleReference -ArgumentList 'kernel32.dll'
        [void]$assembly.MainModule.ModuleReferences.Add($kernel32)
    }
    $methodAttributes = [Mono.Cecil.MethodAttributes](
        [int][Mono.Cecil.MethodAttributes]::Private -bor
        [int][Mono.Cecil.MethodAttributes]::Static -bor
        [int][Mono.Cecil.MethodAttributes]::HideBySig -bor
        [int][Mono.Cecil.MethodAttributes]::PInvokeImpl
    )
    $setter = New-Object Mono.Cecil.MethodDefinition -ArgumentList @(
        'SetThreadUILanguage', $methodAttributes, $assembly.MainModule.TypeSystem.UInt16
    )
    [void]$setter.Parameters.Add((New-Object Mono.Cecil.ParameterDefinition -ArgumentList @(
        'langId', [Mono.Cecil.ParameterAttributes]::None, $assembly.MainModule.TypeSystem.UInt16
    )))
    $pinvokeAttributes = [Mono.Cecil.PInvokeAttributes](
        [int][Mono.Cecil.PInvokeAttributes]::NoMangle -bor
        [int][Mono.Cecil.PInvokeAttributes]::CallConvWinapi
    )
    $setter.PInvokeInfo = New-Object Mono.Cecil.PInvokeInfo -ArgumentList (
        $pinvokeAttributes, 'SetThreadUILanguage', $kernel32
    )
    $setter.ImplAttributes = [Mono.Cecil.MethodImplAttributes]::PreserveSig
    [void]$program.Methods.Add($setter)

    # In 5.8.x (WinUI 3), SetThreadUILanguage forces the zh-CN resource graph replaced by Patch-Pri.ps1 (0x0804).
    # In 6.0.x (.NET 8 WPF), it forces en-US (0x0409) so .NET loads the official en-US satellite assembly.
    $langId = if ($isWpf6) { 0x0419 } else { 0x0804 }
    $processor = $main.Body.GetILProcessor()
    $first = $main.Body.Instructions[0]
    $processor.InsertBefore($first, $processor.Create([Mono.Cecil.Cil.OpCodes]::Ldc_I4, $langId))
    $processor.InsertBefore($first, $processor.Create([Mono.Cecil.Cil.OpCodes]::Call, $setter))
    $processor.InsertBefore($first, $processor.Create([Mono.Cecil.Cil.OpCodes]::Pop))

    # For 6.0.x WPF, also patch ForceChineseCulture to set en-US.
    $forceChineseCulture = $program.Methods | Where-Object { $_.Name -eq 'ForceChineseCulture' } | Select-Object -First 1
    if ($forceChineseCulture) {
        foreach ($instruction in $forceChineseCulture.Body.Instructions) {
            if ($instruction.OpCode.Code -eq [Mono.Cecil.Cil.Code]::Ldstr -and $instruction.Operand -eq 'zh-CN') {
                $instruction.Operand = 'ru-RU'
            }
        }
    }

    # The updater's change log is decoded as question marks outside Chinese Windows.
    # Replace the changelog loads inside every update-display closure with a localized warning.
    $ota = $assembly.MainModule.GetType('XiaomiPcManager.Services.OTAService')
    $patchedDialogs = 0
    if ($ota) {
        foreach ($method in @($ota.Methods)) {
            if (-not $method.HasBody -or $method.Name -notlike '<ShowUpdateWindow*') { continue }
            foreach ($instruction in @($method.Body.Instructions)) {
                if ($instruction.OpCode.Code -ne [Mono.Cecil.Cil.Code]::Ldfld -or
                    -not $instruction.Operand -or $instruction.Operand.Name -ne '_updateChangeLogs') { continue }
                if (-not $instruction.Previous -or
                    $instruction.Previous.OpCode.Code -ne [Mono.Cecil.Cil.Code]::Ldarg_0) { continue }
                $instruction.Previous.OpCode = [Mono.Cecil.Cil.OpCodes]::Nop
                $instruction.Previous.Operand = $null
                $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Ldstr
                $instruction.Operand = $UpdateMessage
                $patchedDialogs += 1
            }
        }
    }
    if ($patchedDialogs -eq 0) {
        Write-Output 'WARN: no update-dialog changelog load found; update windows keep their original behavior.'
    }

    # Hard-coded Chinese literals in native WPF UI (Control Center, notifications,
    # popups, tray tip) are ldstr operands, not resources: replace them exactly.
    $ilPatched = 0
    if ($isWpf6 -and (Test-Path -LiteralPath $IlDictionary -PathType Leaf)) {
        $ilRaw = Get-Content -LiteralPath $IlDictionary -Raw -Encoding UTF8 | ConvertFrom-Json
        $ilMap = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
        $ilCounts = New-Object 'System.Collections.Generic.Dictionary[string,int]' ([StringComparer]::Ordinal)
        foreach ($property in $ilRaw.PSObject.Properties) {
            $ilMap[[string]$property.Name] = [string]$property.Value
            $ilCounts[[string]$property.Name] = 0
        }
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
                    $translation = $null
                    if ($ilMap.TryGetValue([string]$source, [ref]$translation)) {
                        $instruction.Operand = $translation
                        $ilCounts[[string]$source] += 1
                        $ilPatched += 1
                    }
                }
            }
        }
        $missingIl = @($ilCounts.GetEnumerator() | Where-Object { $_.Value -eq 0 } | ForEach-Object { $_.Key })
        if ($missingIl.Count -gt 0) {
            Write-Output ("WARN: IL strings not found in this build: " + ($missingIl -join ' | '))
        }
        Write-Output ("IL literals translated: {0} occurrence(s) of {1} key(s)" -f $ilPatched, $ilMap.Count)
    }

    # Compiled XAML (BAML) strings such as the Control Center edit panel.
    $bamlPatched = 0
    if ($isWpf6 -and (Test-Path -LiteralPath $BamlDictionary -PathType Leaf)) {
        $bamlRaw = Get-Content -LiteralPath $BamlDictionary -Raw -Encoding UTF8 | ConvertFrom-Json
        $bamlEntries = New-Object 'Collections.Generic.List[object]'
        foreach ($item in $bamlRaw) { [void]$bamlEntries.Add($item) }
        $bamlPatched = Invoke-BamlPatch $assembly $bamlEntries.ToArray()
        Write-Output ("BAML strings translated: {0}" -f $bamlPatched)
    }

    New-Item -ItemType Directory -Path (Split-Path -Parent $OutputAssembly) -Force | Out-Null
    $assembly.Write($OutputAssembly)
} finally {
    $assembly.Dispose()
    $resolver.Dispose()
}

$written = [Mono.Cecil.AssemblyDefinition]::ReadAssembly($OutputAssembly)
try {
    $writtenProgram = $written.MainModule.GetType('XiaomiPCManager2.App')
    $isWpfWritten = $writtenProgram -ne $null
    if (-not $writtenProgram) { $writtenProgram = $written.MainModule.GetType('XiaomiPcManager.Program') }
    $writtenMain = $writtenProgram.Methods |
        Where-Object { $_.Name -match 'Main|OnStartup' } | Select-Object -First 1
    $expectedLang = if ($isWpfWritten) { 0x0419 } else { 0x0804 }
    $firstThree = @($writtenMain.Body.Instructions | Select-Object -First 3)
    if ($firstThree.Count -ne 3 -or $firstThree[0].OpCode.Code -ne [Mono.Cecil.Cil.Code]::Ldc_I4 -or
        [int]$firstThree[0].Operand -ne $expectedLang -or $firstThree[1].OpCode.Code -ne [Mono.Cecil.Cil.Code]::Call -or
        $firstThree[2].OpCode.Code -ne [Mono.Cecil.Cil.Code]::Pop) {
        throw 'Post-write verification of the locale patch failed.'
    }
} finally { $written.Dispose() }

Write-Output "Patched assembly ($patchedDialogs update dialog(s)): $OutputAssembly"
