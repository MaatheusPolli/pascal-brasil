# Compila e executa a suíte DUnitX localmente (Win32).
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$version = & (Join-Path $root 'scripts/check-version.ps1')
Write-Host "PascalBrasil $version"
$out  = Join-Path $root 'tests\bin'
New-Item -ItemType Directory -Force $out | Out-Null
$src = 'src;src\Documentos;src\Mascaras;src\Pix;src\Consultas' -split ';' | ForEach-Object { Join-Path $root $_ }
Push-Location (Join-Path $root 'tests')
try {
  $exe = Join-Path $out 'PascalBrasilTests.exe'
  $previousBuild = Get-Item -LiteralPath $exe -ErrorAction SilentlyContinue
  $previousWrite = $previousBuild.LastWriteTimeUtc
  & dcc32 -B -Q "-E$out" "-NU$out" "-U$($src -join ';')" "-NSSystem;Winapi" PascalBrasilTests.dpr
  $build = Get-Item -LiteralPath $exe -ErrorAction SilentlyContinue
  if ($LASTEXITCODE -ne 0 -or !$build -or $build.LastWriteTimeUtc -eq $previousWrite) {
    throw 'dcc32 did not produce a new test executable. Check compiler availability and edition.'
  }
  & $exe --exitbehavior:Continue "--xmlfile:$out\dunitx-results.xml"
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally { Pop-Location }

$vclOut = Join-Path $root 'samples\VclDemo\bin'
New-Item -ItemType Directory -Force $vclOut | Out-Null
Push-Location (Join-Path $root 'samples\VclDemo')
try {
  $vclExe = Join-Path $vclOut 'VclDemo.exe'
  $previousVclWrite = (Get-Item -LiteralPath $vclExe -ErrorAction SilentlyContinue).LastWriteTimeUtc
  & dcc32 -B -Q "-E$vclOut" "-NU$vclOut" "-U$($src -join ';')" "-NSSystem;Winapi;Vcl" VclDemo.dpr
  $vclBuild = Get-Item -LiteralPath $vclExe -ErrorAction SilentlyContinue
  if ($LASTEXITCODE -ne 0 -or !$vclBuild -or $vclBuild.LastWriteTimeUtc -eq $previousVclWrite) {
    throw 'dcc32 did not produce a new VclDemo executable.'
  }
} finally { Pop-Location }
