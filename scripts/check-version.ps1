param(
  [string]$BaseRef
)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$versionPath = 'src/PascalBrasil.Version.pas'

function Read-ProjectVersion([string]$Source) {
  $version = [regex]::Match($Source, "(?m)^\s*PascalBrasilVersion = '((?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*))';")
  $build = [regex]::Match($Source, '(?m)^\s*PascalBrasilBuild = ([1-9][0-9]*);')
  if (!$version.Success -or !$build.Success) {
    throw 'Expected a SemVer version and a positive build number.'
  }
  return @{
    Version = $version.Groups[1].Value
    Build = [int]$build.Groups[1].Value
  }
}

$current = Read-ProjectVersion (Get-Content -Raw (Join-Path $root $versionPath))
$boss = Get-Content -Raw (Join-Path $root 'boss.json') | ConvertFrom-Json
$fullVersion = "$($current.Version)+build.$($current.Build)"
if ($boss.version -cne $current.Version) {
  throw 'boss.json does not match PascalBrasilVersion.'
}
$readme = Get-Content -Raw -Encoding UTF8 (Join-Path $root 'README.md')
if (!$readme.Contains(('`{0}`' -f $fullVersion))) {
  throw 'README.md does not match the full project version.'
}

if ($BaseRef) {
  $changed = & git -C $root diff --name-only $BaseRef HEAD
  if ($LASTEXITCODE -ne 0) { throw "Cannot compare with $BaseRef." }
  if ($changed) {
    $previousFiles = & git -C $root ls-tree --name-only $BaseRef -- $versionPath
    if ($LASTEXITCODE -ne 0) { throw "Cannot inspect $BaseRef." }
    if ($previousFiles) {
      $previous = Read-ProjectVersion ((& git -C $root show "${BaseRef}:$versionPath") -join "`n")
      if ($LASTEXITCODE -ne 0) { throw "Cannot read version in $BaseRef." }
      if ($current.Build -le $previous.Build -or [version]$current.Version -le [version]$previous.Version) {
        throw 'Increase both the build number and the semantic version relative to the base.'
      }
    }
  }
}

$fullVersion
