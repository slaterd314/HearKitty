$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot

function Get-RuntimeFilePath {
    param([string]$Name)

    if ([IO.Path]::IsPathRooted($Name) -or (($Name -split '/') -contains '..')) {
        throw "Invalid runtime file path: $Name"
    }

    $path = Join-Path $repositoryRoot $Name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Missing runtime file: $Name"
    }
    return $path
}

$manifestPath = Join-Path $repositoryRoot 'HearKitty.toc'
$manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8
$versions = [regex]::Matches($manifest, '(?m)^##[ \t]+Version[ \t]*:[ \t]*([0-9]+\.[0-9]+\.[0-9]+(?:-dev)?)[ \t]*\r?$')
if ($versions.Count -ne 1) {
    throw "Expected one '## Version:' entry with major.minor.patch or major.minor.patch-dev in $manifestPath."
}

$version = $versions[0].Groups[1].Value
$files = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
foreach ($name in 'HearKitty.toc', 'Readme.md', 'VgerCore/Readme.md') {
    [void]$files.Add($name)
}
foreach ($line in $manifest -split '\r?\n') {
    $line = $line.Trim()
    if ($line -and -not $line.StartsWith('#')) {
        $name = ($line -split '[ \t]+\[', 2)[0].Replace('\', '/')
        [void]$files.Add($name)
    }
}

# Find assets referenced by the manifest and the Lua and XML files it loads.
$assetReference = [regex]'Interface\\+AddOns\\+HearKitty\\+([^"''\r\n]+)'
$sources = @($manifest)
$sources += foreach ($name in $files) {
    if ([IO.Path]::GetExtension($name) -in '.lua', '.xml') {
        Get-Content -LiteralPath (Get-RuntimeFilePath $name) -Raw -Encoding UTF8
    }
}
foreach ($source in $sources) {
    foreach ($reference in $assetReference.Matches([string]$source)) {
        $name = ($reference.Groups[1].Value -replace '\\+', '/').Trim()
        if (-not [IO.Path]::HasExtension($name)) {
            $name += '.tga'
        }
        [void]$files.Add($name)
    }
}

$entries = [string[]]@($files)
[Array]::Sort($entries, [StringComparer]::Ordinal)

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$buildDirectory = Join-Path $repositoryRoot 'out/build'
[void][IO.Directory]::CreateDirectory($buildDirectory)
$timestamp = [DateTime]::Now.ToString('yyyy-MM-dd_HH-mm-ss', [Globalization.CultureInfo]::InvariantCulture)
$destination = Join-Path $buildDirectory ('HearKitty_{0}_{1}.zip' -f $version, $timestamp)
$temporary = Join-Path $buildDirectory ([Guid]::NewGuid().ToString('N') + '.tmp')
$entryTimestamp = [DateTimeOffset]::new(1980, 1, 1, 0, 0, 0, [TimeSpan]::Zero)

try {
    $archive = [IO.Compression.ZipFile]::Open($temporary, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($name in $entries) {
            $entry = $archive.CreateEntry("HearKitty/$name", [IO.Compression.CompressionLevel]::Optimal)
            $entry.LastWriteTime = $entryTimestamp

            $sourceStream = [IO.File]::OpenRead((Get-RuntimeFilePath $name))
            try {
                $entryStream = $entry.Open()
                try {
                    $sourceStream.CopyTo($entryStream)
                }
                finally {
                    $entryStream.Dispose()
                }
            }
            finally {
                $sourceStream.Dispose()
            }
        }
    }
    finally {
        $archive.Dispose()
    }

    [IO.File]::Move($temporary, $destination)
}
finally {
    [IO.File]::Delete($temporary)
}

$checksum = (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash.ToLowerInvariant()
Write-Output "$destination ($($entries.Count) files)"
Write-Output "SHA-256 $checksum"
