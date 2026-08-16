. (Join-Path $PSScriptRoot 'Common.ps1')

$failed = $false

function Write-Check {
    param([string]$Name, [bool]$Passed, [string]$Details)

    $status = if ($Passed) { 'OK' } else { 'FAIL' }
    Write-Host "[$status] $Name - $Details"
    if (-not $Passed) {
        $script:failed = $true
    }
}

try {
    $configuration = Read-LocalAutoCadConfiguration
    Write-Check 'Local configuration' $true "$($configuration.Year), $($configuration.TargetFramework)"
    Write-Check 'AutoCAD installation' (Test-AutoCadRoot -Path $configuration.Root) $configuration.Root

    foreach ($file in @('acad.exe', 'accoremgd.dll', 'acdbmgd.dll', 'acmgd.dll')) {
        $path = Join-Path $configuration.Root $file
        Write-Check $file (Test-Path -LiteralPath $path -PathType Leaf) $path
    }
}
catch {
    Write-Check 'Local configuration' $false $_.Exception.Message
}

try {
    $dotnet = Get-DotNetExecutable
    $sdkVersion = & $dotnet --version
    Write-Check '.NET SDK' ($LASTEXITCODE -eq 0) "$dotnet ($sdkVersion)"
}
catch {
    Write-Check '.NET SDK' $false $_.Exception.Message
}

if ($failed) {
    exit 1
}

Write-Host 'FDE starter environment is ready.'

