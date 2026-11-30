$make = Get-Command mingw32-make.exe, make.exe -CommandType Application -ErrorAction SilentlyContinue |
    Select-Object -First 1
if (-not $make) {
    throw 'Neither mingw32-make.exe nor make.exe was found in PATH.'
}

$gcc = Get-Command gcc.exe -CommandType Application -ErrorAction Stop
Get-Command g++.exe, ar.exe -CommandType Application -ErrorAction Stop | Out-Null
$msysRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $gcc.Source))
$shell = Join-Path $msysRoot 'usr\bin\sh.exe'
if (-not (Test-Path -LiteralPath $shell -PathType Leaf)) {
    throw "MSYS2 shell not found: $shell"
}
$env:PATH = "$(Split-Path -Parent $shell);$env:PATH"
$env:STC_BUILD_SH = $shell.Replace('\', '/')

function Initialize-BuildLog {
    param([string] $LogPath)
    [System.IO.Directory]::CreateDirectory((Split-Path -Parent $LogPath)) | Out-Null
    [System.IO.File]::WriteAllText($LogPath, '', [System.Text.UTF8Encoding]::new($false))
}

function Invoke-LoggedCommand {
    param(
        [string] $FilePath,
        [string[]] $ArgumentList,
        [string] $LogPath
    )
    $writer = [System.IO.StreamWriter]::new($LogPath, $true, [System.Text.UTF8Encoding]::new($false))
    $writer.AutoFlush = $true
    try {
        $ErrorActionPreference = 'Continue'
        & $FilePath @ArgumentList 2>&1 | ForEach-Object {
            $line = $_.ToString()
            $writer.WriteLine($line)
            Write-Output $line
        }
        $exitCode = $LASTEXITCODE
    }
    finally {
        $writer.Dispose()
    }
    if ($exitCode -ne 0) {
        throw "Command failed with exit code ${exitCode}: $FilePath"
    }
}
