$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$buildDir = Join-Path $root 'build'
. (Join-Path $PSScriptRoot 'build-toolchain.ps1')

if (Test-Path -LiteralPath $buildDir) {
    $buildItem = Get-Item -LiteralPath $buildDir -Force
    if (-not $buildItem.PSIsContainer -or $buildItem.LinkType) {
        throw "The build path must be a regular directory: $buildDir"
    }
    Get-ChildItem -LiteralPath $buildDir -Force | ForEach-Object {
        Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction Stop
    }
}

$logPath = Join-Path $buildDir 'vscode-gcc\compile.log'
Initialize-BuildLog $logPath
Push-Location $root
try {
    Invoke-LoggedCommand $make.Source @('-f', '.vscode/build.mk', '-j4', 'all') $logPath
}
finally {
    Pop-Location
}
