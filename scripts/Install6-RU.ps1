﻿$ErrorActionPreference = 'Stop'
$log = Join-Path $env:TEMP 'ru6_install_log.txt'
function L($s) { Add-Content -Path $log -Value ((Get-Date).ToString('HH:mm:ss') + '  ' + $s) -Encoding UTF8 }
Set-Content -Path $log -Value ("start " + (Get-Date).ToString('HH:mm:ss')) -Encoding UTF8
try {
$R6 = Split-Path -Parent $PSScriptRoot
$appDir = 'C:\Program Files\MI\XiaomiPCManager\6.0.2.47'
$state = Join-Path $R6 'state\6.0.2.47'
$orig = Join-Path $state 'original'
$build = Join-Path $state 'build'
New-Item -ItemType Directory -Force -Path $build | Out-Null
foreach ($rel in 'XiaomiPcManager.dll', 'dist\static\js\main.js', 'Assets\Actions\manager_ddf.json') {
  $o = Join-Path $orig $rel
  if (-not (Test-Path -LiteralPath $o)) {
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $o) | Out-Null
    Copy-Item -LiteralPath (Join-Path $appDir $rel) -Destination $o -Force
    L ("backed up " + $rel)
  }
}

# --- pristine backups (only created once, before anything is overwritten) ---
$origClip = Join-Path $orig 'XiaomiClipboard.dll'
if (-not (Test-Path -LiteralPath $origClip)) {
  Copy-Item -LiteralPath (Join-Path $appDir 'XiaomiClipboard.dll') -Destination $origClip -Force
  L 'backed up original XiaomiClipboard.dll'
}
$origIdx = Join-Path $orig 'dist\index.html'
if (-not (Test-Path -LiteralPath $origIdx)) {
  New-Item -ItemType Directory -Force -Path (Split-Path -Parent $origIdx) | Out-Null
  Copy-Item -LiteralPath (Join-Path $appDir 'dist\index.html') -Destination $origIdx -Force
  L 'backed up original index.html'
}

Get-CimInstance Win32_Process | Where-Object { ($_.Name -match '^(Xiaomi.*|MiSmartShare.*|MiPCAudio|distfile|PcClipboard|OSDUtility|OSDLauncher|PcyybAssistant)\.exe$') -or ($_.ExecutablePath -and $_.ExecutablePath.StartsWith('C:\Program Files\MI\XiaomiPCManager\', [StringComparison]::OrdinalIgnoreCase)) } | ForEach-Object { try { Stop-Process -Id $_.ProcessId -Force -ErrorAction Stop; L ("stopped " + $_.Name + " " + $_.ProcessId) } catch { } }
Start-Sleep 2

# --- web bundle (WebView2 React app) ---
$webRu = Join-Path $R6 'translations\web-ru.json'
foreach ($rel in 'dist\static\js\main.js', 'Assets\Actions\manager_ddf.json') {
  $src = Join-Path $orig $rel; $dst = Join-Path $build $rel
  & (Join-Path $R6 'scripts\Patch-Web.ps1') -InputBundle $src -OutputBundle $dst -TranslationPath $webRu *>> $log
  L ("web patched: " + $rel)
}

# --- main WPF assembly: culture, OTA message, IL literals, BAML strings ---
$cecil = Join-Path $R6 '.tools\Mono.Cecil.0.11.6\lib\net40\Mono.Cecil.dll'
if (-not (Test-Path -LiteralPath $cecil)) {
  L 'Mono.Cecil not found; downloading from NuGet...'
  $tools = Join-Path $R6 '.tools'
  New-Item -ItemType Directory -Force -Path $tools | Out-Null
  $nupkg = Join-Path $tools 'Mono.Cecil.0.11.6.nupkg'
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  Invoke-WebRequest -Uri 'https://www.nuget.org/api/v2/package/Mono.Cecil/0.11.6' -OutFile $nupkg -UseBasicParsing
  $zip = Join-Path $tools 'Mono.Cecil.0.11.6.zip'
  Copy-Item -LiteralPath $nupkg -Destination $zip -Force
  $dir = Join-Path $tools 'Mono.Cecil.0.11.6'
  if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  [IO.Compression.ZipFile]::ExtractToDirectory($zip, $dir)
  Remove-Item -LiteralPath $zip -Force
  if (-not (Test-Path -LiteralPath $cecil)) { throw ('Mono.Cecil download failed: ' + $cecil) }
}
$msg = 'Доступна новая версия. После обновления заново установите русификацию.'
& (Join-Path $R6 'scripts\Patch-Assembly-ru.ps1') -InputAssembly (Join-Path $orig 'XiaomiPcManager.dll') -OutputAssembly (Join-Path $build 'XiaomiPcManager.dll') -CecilPath $cecil -UpdateMessage $msg -AppDirectory $appDir *>> $log
L 'assembly patched'

# --- clipboard app (XiaomiClipboard.dll) ---
& (Join-Path $R6 'scripts\Patch-Clipboard6.ps1') -InputAssembly $origClip -OutputAssembly (Join-Path $build 'XiaomiClipboard.dll') -TranslationPath (Join-Path $R6 'translations\xiaomiclipboard-ru.json') -CecilPath $cecil *>> $log
L 'clipboard patched'

# --- ru-RU satellite resources ---
$rows = Get-Content (Join-Path $R6 'translations\strings-ru.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$tmpRes = Join-Path $env:TEMP 'strings.ru-RU.resources'
if (Test-Path $tmpRes) { Remove-Item $tmpRes -Force }
$rw = New-Object System.Resources.ResourceWriter($tmpRes)
foreach ($r in $rows) { $rw.AddResource([string]$r.Key, [string]$r.Value) }
$rw.Generate(); $rw.Close()
$resBytes = [IO.File]::ReadAllBytes($tmpRes)
[void][Reflection.Assembly]::LoadFrom($cecil)
$sat = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((Join-Path $appDir 'en-US\XiaomiPCManager.resources.dll'))
try {
  $sat.Name.Culture = 'ru-RU'
  foreach ($r in @($sat.MainModule.Resources)) { $sat.MainModule.Resources.Remove($r) }
  $er = New-Object Mono.Cecil.EmbeddedResource -ArgumentList @('XiaomiPCManager2.Resources.Strings.ru-RU.resources', [Mono.Cecil.ManifestResourceAttributes]::Public, $resBytes)
  $sat.MainModule.Resources.Add($er)
  $ruDir = Join-Path $appDir 'ru-RU'; New-Item -ItemType Directory -Force -Path $ruDir | Out-Null
  $sat.Write((Join-Path $ruDir 'XiaomiPCManager.resources.dll'))
  L ("satellite written rows=" + $rows.Count)
} finally { $sat.Dispose() }

# --- install built files ---
foreach ($rel in 'dist\static\js\main.js', 'Assets\Actions\manager_ddf.json', 'XiaomiPcManager.dll', 'XiaomiClipboard.dll') {
  Copy-Item -LiteralPath (Join-Path $build $rel) -Destination (Join-Path $appDir $rel) -Force
  L ("installed " + $rel)
}

# --- runtime fix layer + patched index.html ---
Copy-Item -LiteralPath (Join-Path $R6 'scripts\ru-fix.js') -Destination (Join-Path $appDir 'dist\ru-fix.js') -Force
$idx = Get-Content -LiteralPath $origIdx -Raw -Encoding UTF8
$idx = $idx -replace 'lang="zh-CN"', 'lang="ru"'
$idx = [regex]::Replace($idx, '<title>[^<]*</title>', '<title>Xiaomi PC Manager</title>')
if ($idx -notmatch 'ru-fix\.js') { $idx = $idx -replace '</body>', '<script src="./ru-fix.js"></script></body>' }
[IO.File]::WriteAllText((Join-Path $appDir 'dist\index.html'), $idx, (New-Object Text.UTF8Encoding($false)))
L 'ru-fix.js + index.html installed'
L 'DONE'
} catch { L ("EXCEPTION: " + $_.Exception.Message) }
