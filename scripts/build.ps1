param(
    [ValidateSet('Debug', 'Release')]
    [string]$Configuration = 'Debug'
)

. (Join-Path $PSScriptRoot 'Common.ps1')

$starterRoot = Get-StarterRoot
$autoCad = Read-LocalAutoCadConfiguration
$dotnet = Get-DotNetExecutable
$project = Join-Path $starterRoot 'src\HelloCad\HelloCad.csproj'

& $dotnet build $project --configuration $Configuration
if ($LASTEXITCODE -ne 0) {
    throw "dotnet build failed with exit code $LASTEXITCODE."
}

$sourceDirectory = Join-Path $starterRoot "src\HelloCad\bin\$Configuration\$($autoCad.TargetFramework)"
$artifactDirectory = Join-Path $starterRoot 'artifacts\plugin'
New-Item -ItemType Directory -Path $artifactDirectory -Force | Out-Null

foreach ($extension in @('dll', 'pdb', 'xml')) {
    $source = Join-Path $sourceDirectory "FdeCadPluginStarter.$extension"
    if (Test-Path -LiteralPath $source -PathType Leaf) {
        Copy-Item -LiteralPath $source -Destination $artifactDirectory -Force
    }
}

Write-Host "Plugin artifacts: $artifactDirectory"

