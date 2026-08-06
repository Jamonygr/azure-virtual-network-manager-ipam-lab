[CmdletBinding()]
param(
  [ValidateSet('all', 'fmt', 'validate', 'test', 'tflint', 'trivy', 'checkov', 'gitleaks', 'policy', 'docs', 'links', 'actionlint', 'go')]
  [string]$Check = 'all'
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $repositoryRoot

function Invoke-CheckedCommand {
  param([string]$Name, [scriptblock]$Command)
  Write-Host "`n==> $Name" -ForegroundColor Cyan
  & $Command
  if ($LASTEXITCODE -ne 0) { throw "$Name failed with exit code $LASTEXITCODE." }
}

$checks = if ($Check -eq 'all') {
  @('fmt', 'validate', 'test', 'tflint', 'trivy', 'checkov', 'gitleaks', 'policy', 'docs', 'links', 'actionlint', 'go')
} else {
  @($Check)
}

foreach ($item in $checks) {
  switch ($item) {
    'fmt'      { Invoke-CheckedCommand 'Terraform format' { terraform fmt -check -recursive -diff } }
    'validate' {
      Invoke-CheckedCommand 'Terraform init' { terraform init -backend=false -lockfile=readonly -input=false }
      Invoke-CheckedCommand 'Terraform validate' { terraform validate -no-color }
    }
    'test'     { Invoke-CheckedCommand 'Terraform tests' { terraform test -no-color } }
    'tflint'   {
      Invoke-CheckedCommand 'TFLint init' { tflint --init }
      Invoke-CheckedCommand 'TFLint' { tflint --recursive }
    }
    'trivy'    { Invoke-CheckedCommand 'Trivy' { trivy config --exit-code 1 --severity MEDIUM,HIGH,CRITICAL --ignorefile .trivyignore.yaml . } }
    'checkov'  {
      if (Get-Command checkov -ErrorAction SilentlyContinue) {
        Invoke-CheckedCommand 'Checkov' { checkov --directory . --config-file .checkov.yml }
      } elseif (Get-Command docker -ErrorAction SilentlyContinue) {
        Invoke-CheckedCommand 'Checkov (container)' {
          docker run --rm --volume "${repositoryRoot}:/workspace" --workdir /workspace bridgecrew/checkov@sha256:51bebaca76536e985118a6af41ff4811a1b909a5e370492a955b4b6c82da6a88 --directory . --config-file .checkov.yml --compact
        }
      } else {
        throw 'Checkov or Docker is required.'
      }
    }
    'gitleaks' { Invoke-CheckedCommand 'Gitleaks' { gitleaks detect --source . --no-git --config .gitleaks.toml --redact } }
    'policy'   {
      Invoke-CheckedCommand 'Conftest secure fixture' { conftest test tests/policy/secure-plan.json --policy policies --all-namespaces }
      & conftest test tests/policy/insecure-plan.json --policy policies --all-namespaces
      if ($LASTEXITCODE -eq 0) { throw 'The intentionally insecure policy fixture was not denied.' }
      Write-Host 'The insecure fixture was denied as expected.'
    }
    'docs'     { & "$PSScriptRoot/generate-terraform-docs.ps1" -Check }
    'links'    { & "$PSScriptRoot/test-markdown-links.ps1" }
    'actionlint' {
      Invoke-CheckedCommand 'Actionlint' {
        $workflowFiles = Get-ChildItem -LiteralPath .github/workflows -File -Filter '*.yml' | Select-Object -ExpandProperty FullName
        actionlint @workflowFiles
      }
    }
    'go'       { Invoke-CheckedCommand 'Go tests' { Push-Location tests; try { go test -v -timeout 10m ./... } finally { Pop-Location } } }
  }
}
