Add-Type -Path '.tools\Mono.Cecil.0.11.6\lib\net40\Mono.Cecil.dll'
$resolver = New-Object Mono.Cecil.DefaultAssemblyResolver
$resolver.AddSearchDirectory('C:\Program Files\MI\XiaomiPCManager\6.0.2.30')
$reader = New-Object Mono.Cecil.ReaderParameters
$reader.AssemblyResolver = $resolver
$assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly('C:\Program Files\MI\XiaomiPCManager\6.0.2.30\XiaomiPCManager.dll', $reader)

Write-Host "Assembly Name: $($assembly.Name.Name)"
if ($assembly.EntryPoint) {
    Write-Host "EntryPoint: $($assembly.EntryPoint.DeclaringType.FullName).$($assembly.EntryPoint.Name)"
} else {
    Write-Host "No EntryPoint defined."
}

Write-Host "--- Embedded Resources ---"
foreach ($res in $assembly.MainModule.Resources) {
    Write-Host "Resource: $($res.Name), Type: $($res.ResourceType)"
}

Write-Host "--- Types matching App / Program / Culture ---"
foreach ($t in $assembly.MainModule.Types) {
    if ($t.Name -match 'Program|App|Main|Culture|Locale') {
        Write-Host "Type: $($t.FullName)"
        foreach ($m in $t.Methods) {
            if ($m.Name -match 'Main|Init|Start|Load|Culture') {
                Write-Host "   Method: $($m.Name)"
            }
        }
    }
}
