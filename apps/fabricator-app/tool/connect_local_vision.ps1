param([string]$Device = '3416469889000Y9')
$ErrorActionPreference = 'Stop'
$ollamaExe = Join-Path $env:LOCALAPPDATA 'Programs/Ollama/ollama.exe'
if (!(Test-Path -LiteralPath $ollamaExe)) { throw 'Install Ollama for Windows first.' }
try { Invoke-RestMethod 'http://127.0.0.1:11434/api/version' -TimeoutSec 3 | Out-Null }
catch {
  $env:OLLAMA_HOST = '127.0.0.1:11434'
  Start-Process -FilePath $ollamaExe -ArgumentList 'serve' -WindowStyle Hidden
  Start-Sleep -Seconds 3
}
$models = Invoke-RestMethod 'http://127.0.0.1:11434/api/tags'
if (!($models.models.name -contains 'gemma3:4b')) {
  & $ollamaExe pull gemma3:4b
  if ($LASTEXITCODE -ne 0) { throw 'Vision model download failed.' }
}
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot '../../..')
$adb = Join-Path $repoRoot '.tools/scrcpy/scrcpy-win64-v3.3.4/adb.exe'
& $adb -s $Device reverse tcp:11434 tcp:11434
if ($LASTEXITCODE -ne 0) { throw 'Connect the phone with USB debugging enabled.' }
Write-Host 'Local image AI is ready. Keep this PC running and the phone connected by USB.'
