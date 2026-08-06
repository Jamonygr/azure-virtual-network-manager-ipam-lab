[CmdletBinding()]
param(
  [switch]$Check
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if (-not (Get-Command terraform-docs -ErrorAction SilentlyContinue)) {
  throw 'terraform-docs is required. See https://terraform-docs.io/user-guide/installation/.'
}

$targets = @(
  @{ Source = $repositoryRoot; Output = (Join-Path $repositoryRoot 'docs/generated/terraform.md') }
)

Get-ChildItem -LiteralPath (Join-Path $repositoryRoot 'modules') -Directory | Sort-Object Name | ForEach-Object {
  $targets += @{ Source = $_.FullName; Output = (Join-Path $_.FullName 'README.md') }
}

$drift = [System.Collections.Generic.List[string]]::new()
foreach ($target in $targets) {
  $generated = (& terraform-docs markdown table --hide modules $target.Source | Out-String).TrimEnd() + "`n"

  if ($Check) {
    $current = if (Test-Path -LiteralPath $target.Output) {
      (Get-Content -LiteralPath $target.Output -Raw).Replace("`r`n", "`n")
    } else {
      ''
    }
    if ($current -ne $generated.Replace("`r`n", "`n")) {
      $drift.Add([IO.Path]::GetRelativePath($repositoryRoot, $target.Output))
    }
  } else {
    [IO.File]::WriteAllText($target.Output, $generated, [Text.UTF8Encoding]::new($false))
    Write-Host "Generated $([IO.Path]::GetRelativePath($repositoryRoot, $target.Output))"
  }
}

if ($drift.Count -gt 0) {
  throw "terraform-docs output is stale: $($drift -join ', '). Run ./scripts/generate-terraform-docs.ps1."
}
