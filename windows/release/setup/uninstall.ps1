# Removes Song2Vid for the current Windows user: the installed folder and the Start menu shortcut.
# Never touches the person's videos, settings (%APPDATA%\Song2Vid) or PATH.
#   -Log <file>   also write what was printed to <file>
param([string]$Log)
$ErrorActionPreference = 'Stop'
$lines = [System.Collections.Generic.List[string]]::new()
function Say([string]$text) { Write-Host $text; $lines.Add($text) }
$code = 0
try {
  $target = Join-Path $env:LOCALAPPDATA 'Programs\Song2Vid'
  $running = @(Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -and $_.ExecutablePath.StartsWith("$target\", [StringComparison]::OrdinalIgnoreCase) })
  if ($running.Count -gt 0) { throw 'Song2Vid is running. Close it, then run Uninstall Song2Vid.cmd again.' }
  Set-Location -LiteralPath ([IO.Path]::GetTempPath())
  $shortcutPath = Join-Path ([Environment]::GetFolderPath('Programs')) 'Song2Vid.lnk'
  if (Test-Path -LiteralPath $shortcutPath) { Remove-Item -LiteralPath $shortcutPath -Force }
  if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Recurse -Force }
  Say 'Song2Vid is removed. Your videos and settings were left where they are.'
  $bin = Join-Path $target 'resources\bin\win32-x64'
  if (([Environment]::GetEnvironmentVariable('Path', 'User') -split ';') -contains $bin) {
    Say "Your PATH still lists $bin. You can remove it in Settings > System > About > Advanced system settings > Environment Variables."
  }
} catch {
  $code = 1
  Say "Song2Vid was not removed: $($_.Exception.Message)"
}
if ($Log) { $lines | Set-Content -LiteralPath $Log -Encoding UTF8 }
exit $code
