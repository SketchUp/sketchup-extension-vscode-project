param(
  [string]$OutputPath = (Join-Path $PSScriptRoot '..\dist\SketchUpPipes.rbz')
)

$repositoryRoot = Split-Path -Parent $PSScriptRoot
$registrationFile = Join-Path $repositoryRoot 'src\sketchup_pipes.rb'
$supportFolder = Join-Path $repositoryRoot 'src\sketchup_pipes'
$licenseFile = Join-Path $repositoryRoot 'LICENSE.md'
$resolvedOutput = [System.IO.Path]::GetFullPath($OutputPath)
$outputDirectory = Split-Path -Parent $resolvedOutput
$temporaryZip = "$resolvedOutput.zip"

if (-not (Test-Path $registrationFile) -or -not (Test-Path $supportFolder) -or -not (Test-Path $licenseFile)) {
  throw 'The SketchUp Pipes registration file, support folder, or license is missing.'
}

New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
if (Test-Path $temporaryZip) {
  Remove-Item -LiteralPath $temporaryZip -Force
}
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [System.IO.Compression.ZipFile]::Open(
  $temporaryZip,
  [System.IO.Compression.ZipArchiveMode]::Create
)
try {
  [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
    $archive,
    $registrationFile,
    'sketchup_pipes.rb'
  ) | Out-Null
  [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
    $archive,
    $licenseFile,
    'sketchup_pipes/LICENSE.md'
  ) | Out-Null
  Get-ChildItem -LiteralPath $supportFolder -Recurse -File | ForEach-Object {
    $relativePath = $_.FullName.Substring($supportFolder.Length).TrimStart('\').Replace('\', '/')
    $entryName = "sketchup_pipes/$relativePath"
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
      $archive,
      $_.FullName,
      $entryName
    ) | Out-Null
  }
} finally {
  $archive.Dispose()
}
Move-Item -Path $temporaryZip -Destination $resolvedOutput -Force
Write-Output "Created $resolvedOutput"
