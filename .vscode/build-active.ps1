param(
    [Parameter(Mandatory = $true)]
    [string] $Source
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$sourceFile = Get-Item -LiteralPath $Source -ErrorAction Stop
if ($sourceFile.PSIsContainer -or $sourceFile.Extension -notin @('.c', '.cpp')) {
    throw 'Select a C or C++ source file before building.'
}

. (Join-Path $PSScriptRoot 'build-toolchain.ps1')
$buildDir = Join-Path $root 'build\vscode-debug'
$logPath = Join-Path $root 'build\vscode-gcc\compile.log'
$output = Join-Path $buildDir 'active.exe'
$testDir = Join-Path $root 'tests'
$isLibrarySource = $sourceFile.DirectoryName -eq (Join-Path $root 'src')
$isTestRunner = $sourceFile.FullName -eq (Join-Path $testDir 'main.c')
$isTestSuite = $sourceFile.DirectoryName -eq $testDir -and $sourceFile.Name -like '*_test.c'
$makeTarget = if ($isLibrarySource -or $isTestRunner) {
    'build/vscode-debug/tests/test_all.exe'
} else {
    'build/vscode-debug/libstc.a'
}

Initialize-BuildLog $logPath
Push-Location $root
try {
    if (Test-Path -LiteralPath $output) {
        Remove-Item -LiteralPath $output -Force
    }
    Invoke-LoggedCommand $make.Source @(
        '-f', '.vscode/build.mk', '-j4', 'BUILD=build/vscode-debug',
        'CFLAGS=-std=c11 -Iinclude -O0 -g3 -Wall -Wextra -Wconversion -Wswitch-enum -Wno-missing-field-initializers',
        $makeTarget
    ) $logPath

    if ($isLibrarySource) {
        $members = & ar.exe t (Join-Path $buildDir 'libstc.a')
        if ($LASTEXITCODE -ne 0 -or ($sourceFile.BaseName + '.o') -notin $members) {
            throw "The selected source is not part of the STC library: $($sourceFile.FullName)"
        }
    }

    if ($isLibrarySource -or $isTestRunner) {
        Copy-Item -LiteralPath (Join-Path $buildDir 'tests\test_all.exe') -Destination $output
    } else {
        $compiler = if ($sourceFile.Extension -eq '.cpp') { 'g++.exe' } else { 'gcc.exe' }
        $standard = if ($sourceFile.Extension -eq '.cpp') { '-std=c++20' } else { '-std=c11' }
        $sources = @($sourceFile.FullName)
        if ($isTestSuite) {
            $sources += (Join-Path $testDir 'main.c')
        }
        $arguments = @($standard, '-O0', '-g3', '-Wall', '-Iinclude') + $sources +
            @((Join-Path $buildDir 'libstc.a'), '-fopenmp', '-o', $output)
        Invoke-LoggedCommand $compiler $arguments $logPath
    }
    Write-Host "Built $output"
}
finally {
    Pop-Location
}
