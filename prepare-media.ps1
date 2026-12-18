$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (!(Get-Command ffmpeg -ErrorAction SilentlyContinue)) { throw 'Install FFmpeg first: winget install Gyan.FFmpeg' }
$root = (Get-Item .\photos).FullName
Get-ChildItem $root -Recurse -File | Where-Object { $_.Extension -match '^\.(mp4|mov|webm)$' } | ForEach-Object {
    $relative = $_.FullName.Substring($root.Length + 1)
    $preview = Join-Path $PSScriptRoot ('previews\' + [IO.Path]::ChangeExtension($relative,'mp4'))
    $poster = Join-Path $PSScriptRoot ('thumbnails\' + [IO.Path]::ChangeExtension($relative,'webp'))
    foreach ($path in @($preview,$poster)) { New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null }
    Write-Host "Processing $relative"
    if (!(Test-Path $preview)) {
        & ffmpeg -hide_banner -loglevel error -y -i $_.FullName -map 0:v:0 -vf "scale=w='min(1920,iw)':h='min(1080,ih)':force_original_aspect_ratio=decrease:force_divisible_by=2,fps=30" -c:v libx264 -preset fast -crf 23 -maxrate 2500k -bufsize 5000k -pix_fmt yuv420p -an -movflags +faststart $preview
        if ($LASTEXITCODE -ne 0) { Remove-Item $preview -ErrorAction SilentlyContinue; throw "Preview failed: $relative" }
    }
    if (!(Test-Path $poster)) {
        & ffmpeg -hide_banner -loglevel error -y -ss 1 -i $preview -frames:v 1 -c:v libwebp -quality 85 $poster
        if (!(Test-Path $poster)) { & ffmpeg -hide_banner -loglevel error -y -i $preview -frames:v 1 -c:v libwebp -quality 85 $poster }
        if ($LASTEXITCODE -ne 0 -or !(Test-Path $poster)) { throw "Thumbnail failed: $relative" }
    }
}
Write-Host 'Finished. Original videos are unchanged.'
