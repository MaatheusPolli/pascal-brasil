# Compila e executa a suíte DUnitX localmente (Win32).
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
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
  exit $LASTEXITCODE
} finally { Pop-Location }
