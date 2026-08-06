[CmdletBinding()]
param(
  [string]$Root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
)

$ErrorActionPreference = 'Stop'
$failures = [System.Collections.Generic.List[string]]::new()
$markdownFiles = Get-ChildItem -LiteralPath $Root -Recurse -File -Filter '*.md' |
  Where-Object { $_.FullName -notmatch '[\\/]\.terraform[\\/]' }

foreach ($file in $markdownFiles) {
  $content = Get-Content -LiteralPath $file.FullName -Raw
  $matches = [regex]::Matches($content, '!?(?:\[[^\]]*\])\((?<target>[^)]+)\)')

  foreach ($match in $matches) {
    $target = $match.Groups['target'].Value.Trim()
    if ($target.StartsWith('<')) {
      $closing = $target.IndexOf('>')
      if ($closing -gt 0) { $target = $target.Substring(1, $closing - 1) }
    } else {
      $target = ($target -split '\s+')[0]
    }

    if ($target -match '^(?:https?://|mailto:|#|data:)' -or [string]::IsNullOrWhiteSpace($target)) {
      continue
    }

    $target = [Uri]::UnescapeDataString(($target -split '[#?]')[0])
    $candidate = Join-Path $file.DirectoryName $target
    if (-not (Test-Path -LiteralPath $candidate)) {
      $relativeFile = [IO.Path]::GetRelativePath($Root, $file.FullName)
      $failures.Add("$relativeFile -> $target")
    }
  }
}

if ($failures.Count -gt 0) {
  Write-Error ("Broken local Markdown links:`n - " + ($failures -join "`n - "))
}

Write-Host "Checked $($markdownFiles.Count) Markdown files; all local links resolve."
