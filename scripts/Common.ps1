Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-StarterRoot {
    return [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
}

function Get-SupportedAutoCadVersions {
    return [ordered]@{
        '2018' = [pscustomobject]@{ Series = 'R22.0'; TargetFramework = 'net46' }
        '2019' = [pscustomobject]@{ Series = 'R23.0'; TargetFramework = 'net47' }
        '2020' = [pscustomobject]@{ Series = 'R23.1'; TargetFramework = 'net47' }
        '2021' = [pscustomobject]@{ Series = 'R24.0'; TargetFramework = 'net48' }
        '2022' = [pscustomobject]@{ Series = 'R24.1'; TargetFramework = 'net48' }
        '2023' = [pscustomobject]@{ Series = 'R24.2'; TargetFramework = 'net48' }
        '2024' = [pscustomobject]@{ Series = 'R24.3'; TargetFramework = 'net48' }
    }
}

function Test-AutoCadRoot {
    param([Parameter(Mandatory = $true)][string]$Path)

    $requiredFiles = @('acad.exe', 'accoremgd.dll', 'acdbmgd.dll', 'acmgd.dll')
    foreach ($file in $requiredFiles) {
        if (-not (Test-Path -LiteralPath (Join-Path $Path $file) -PathType Leaf)) {
            return $false
        }
    }

    return $true
}

function Find-AutoCadInstallations {
    $supported = Get-SupportedAutoCadVersions
    $results = @()
    $autodeskRoot = Join-Path $env:ProgramFiles 'Autodesk'

    if (Test-Path -LiteralPath $autodeskRoot -PathType Container) {
        foreach ($directory in Get-ChildItem -LiteralPath $autodeskRoot -Directory -ErrorAction SilentlyContinue) {
            if ($directory.Name -match 'AutoCAD\s+(20(?:18|19|20|21|22|23|24))') {
                $year = $Matches[1]
                if ($supported.Contains($year) -and (Test-AutoCadRoot -Path $directory.FullName)) {
                    $results += [pscustomobject]@{
                        Year = $year
                        Root = $directory.FullName
                    }
                }
            }
        }
    }

    return @($results | Sort-Object Year -Descending -Unique)
}

function Resolve-AutoCadConfiguration {
    param(
        [string]$AutoCadRoot,
        [string]$AutoCadYear
    )

    $supported = Get-SupportedAutoCadVersions

    if ($AutoCadRoot) {
        $resolvedRoot = [System.IO.Path]::GetFullPath($AutoCadRoot)
        if (-not (Test-AutoCadRoot -Path $resolvedRoot)) {
            throw "The selected directory is not a complete AutoCAD installation: $resolvedRoot"
        }

        if (-not $AutoCadYear -and $resolvedRoot -match '20(?:18|19|20|21|22|23|24)') {
            $AutoCadYear = $Matches[0]
        }

        if (-not $AutoCadYear) {
            throw 'AutoCAD year could not be inferred. Pass -AutoCadYear explicitly.'
        }

        if (-not $supported.Contains($AutoCadYear)) {
            throw "AutoCAD $AutoCadYear is outside the supported 2018-2024 range."
        }

        return [pscustomobject]@{
            Year = $AutoCadYear
            Root = $resolvedRoot
            Series = $supported[$AutoCadYear].Series
            TargetFramework = $supported[$AutoCadYear].TargetFramework
        }
    }

    $installs = @(Find-AutoCadInstallations)
    if ($AutoCadYear) {
        $installs = @($installs | Where-Object Year -EQ $AutoCadYear)
    }

    if ($installs.Count -eq 0) {
        throw 'No supported AutoCAD installation was found. Pass -AutoCadRoot and -AutoCadYear.'
    }

    $selected = $installs[0]
    return [pscustomobject]@{
        Year = $selected.Year
        Root = $selected.Root
        Series = $supported[$selected.Year].Series
        TargetFramework = $supported[$selected.Year].TargetFramework
    }
}

function Write-LocalAutoCadProps {
    param([Parameter(Mandatory = $true)]$Configuration)

    $starterRoot = Get-StarterRoot
    $localDirectory = Join-Path $starterRoot '.local'
    $propsPath = Join-Path $localDirectory 'AutoCad.props'
    New-Item -ItemType Directory -Path $localDirectory -Force | Out-Null

    $escapedRoot = [System.Security.SecurityElement]::Escape($Configuration.Root)
    $content = @"
<Project>
  <PropertyGroup>
    <FdeAutoCadRoot>$escapedRoot</FdeAutoCadRoot>
    <FdeAutoCadYear>$($Configuration.Year)</FdeAutoCadYear>
    <FdeAutoCadSeries>$($Configuration.Series)</FdeAutoCadSeries>
    <FdeTargetFramework>$($Configuration.TargetFramework)</FdeTargetFramework>
  </PropertyGroup>
</Project>
"@
    [System.IO.File]::WriteAllText($propsPath, $content, [System.Text.UTF8Encoding]::new($false))
    return $propsPath
}

function Read-LocalAutoCadConfiguration {
    $propsPath = Join-Path (Get-StarterRoot) '.local\AutoCad.props'
    if (-not (Test-Path -LiteralPath $propsPath -PathType Leaf)) {
        throw 'Local AutoCAD configuration is missing. Run scripts/bootstrap.ps1 first.'
    }

    [xml]$props = Get-Content -LiteralPath $propsPath -Raw
    $group = $props.Project.PropertyGroup
    return [pscustomobject]@{
        Root = [string]$group.FdeAutoCadRoot
        Year = [string]$group.FdeAutoCadYear
        Series = [string]$group.FdeAutoCadSeries
        TargetFramework = [string]$group.FdeTargetFramework
    }
}

function Get-DotNetExecutable {
    $localDotNet = Join-Path (Get-StarterRoot) '.tools\dotnet\dotnet.exe'
    if (Test-Path -LiteralPath $localDotNet -PathType Leaf) {
        return $localDotNet
    }

    $command = Get-Command dotnet -ErrorAction SilentlyContinue
    if ($command) {
        return $command.Source
    }

    throw 'The .NET SDK was not found. Run scripts/bootstrap.ps1 first.'
}

