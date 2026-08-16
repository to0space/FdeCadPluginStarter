param(
    [string]$AutoCadRoot,
    [ValidateSet('2018', '2019', '2020', '2021', '2022', '2023', '2024')]
    [string]$AutoCadYear,
    [switch]$SkipDotNetInstall
)

. (Join-Path $PSScriptRoot 'Common.ps1')

$starterRoot = Get-StarterRoot
$configuration = Resolve-AutoCadConfiguration -AutoCadRoot $AutoCadRoot -AutoCadYear $AutoCadYear
$propsPath = Write-LocalAutoCadProps -Configuration $configuration

Write-Host "AutoCAD $($configuration.Year): $($configuration.Root)"
Write-Host "Target framework: $($configuration.TargetFramework)"
Write-Host "Local configuration: $propsPath"

$requiredSdkVersion = ((Get-Content -LiteralPath (Join-Path $starterRoot 'global.json') -Raw) | ConvertFrom-Json).sdk.version
$dotnet = $null
$existingDotNet = Get-Command dotnet -ErrorAction SilentlyContinue
if ($existingDotNet) {
    $installedSdks = @(& $existingDotNet.Source --list-sdks)
    if ($installedSdks | Where-Object { $_ -like "$requiredSdkVersion *" }) {
        $dotnet = $existingDotNet.Source
    }
}

if (-not $dotnet) {
    $localDotNet = Join-Path $starterRoot '.tools\dotnet\dotnet.exe'
    if (Test-Path -LiteralPath $localDotNet -PathType Leaf) {
        $localVersion = & $localDotNet --version
        if ($localVersion -eq $requiredSdkVersion) {
            $dotnet = $localDotNet
        }
    }
}

if (-not $dotnet) {
    if ($SkipDotNetInstall) {
        throw ".NET SDK $requiredSdkVersion is required and was not found."
    }

    $toolsDirectory = Join-Path $starterRoot '.tools'
    $dotnetDirectory = Join-Path $toolsDirectory 'dotnet'
    $installerPath = Join-Path $toolsDirectory 'dotnet-install.ps1'
    New-Item -ItemType Directory -Path $toolsDirectory -Force | Out-Null

    Write-Host "Downloading Microsoft dotnet-install.ps1..."
    Invoke-WebRequest -UseBasicParsing `
        -Uri 'https://dot.net/v1/dotnet-install.ps1' `
        -OutFile $installerPath

    & $installerPath -Version $requiredSdkVersion -InstallDir $dotnetDirectory -NoPath
    $dotnet = Join-Path $dotnetDirectory 'dotnet.exe'
}

Write-Host "Using dotnet: $dotnet"
& $dotnet restore (Join-Path $starterRoot 'src\HelloCad\HelloCad.csproj')
if ($LASTEXITCODE -ne 0) {
    throw "dotnet restore failed with exit code $LASTEXITCODE."
}

Write-Host 'FDE starter bootstrap completed.'

