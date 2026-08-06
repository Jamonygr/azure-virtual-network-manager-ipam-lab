[CmdletBinding()]
param(
  [ValidateSet('HubAndSpoke', 'Mesh')]
  [string]$ExpectedTopology,
  [int]$TimeoutMinutes = 30,
  [int]$PollSeconds = 30,
  [switch]$SkipTrafficTests
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $repositoryRoot

if (-not (Get-Command az -ErrorAction SilentlyContinue)) { throw 'Azure CLI is required.' }
if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) { throw 'Terraform is required.' }

$outputs = terraform output -json | ConvertFrom-Json -AsHashtable
if ($LASTEXITCODE -ne 0) { throw 'Unable to read Terraform outputs.' }

function Get-OutputValue([string]$Name) {
  if (-not $outputs.ContainsKey($Name)) { throw "Missing Terraform output: $Name" }
  return $outputs[$Name].value
}

$actualTopology = Get-OutputValue 'topology_mode'
if ($actualTopology -ne $ExpectedTopology) {
  throw "Expected topology $ExpectedTopology but Terraform reports $actualTopology."
}

$prefixes = Get-OutputValue 'allocated_vnet_prefixes'
$allPrefixes = @($prefixes.hub) + @($prefixes.workloads.Values)
if (($allPrefixes | Sort-Object -Unique).Count -ne $allPrefixes.Count) {
  throw 'IPAM returned duplicate VNet prefixes.'
}
Write-Host "IPAM allocated distinct prefixes: $($allPrefixes -join ', ')"

$configurationIds = Get-OutputValue 'configuration_ids'
$networkGroupIds = Get-OutputValue 'network_group_ids'
$vnetIds = Get-OutputValue 'virtual_network_ids'
$networkManagerId = Get-OutputValue 'network_manager_id'
$deadline = (Get-Date).AddMinutes($TimeoutMinutes)

foreach ($id in @($configurationIds.Values) + @($networkGroupIds.Values) + @((Get-OutputValue 'ipam_pool_ids').Values)) {
  az resource show --ids $id --only-show-errors --output none
  if ($LASTEXITCODE -ne 0) { throw "Azure resource was not found: $id" }
}

$managerMatch = [regex]::Match($networkManagerId, '/resourceGroups/(?<rg>[^/]+)/providers/Microsoft.Network/networkManagers/(?<name>[^/]+)', 'IgnoreCase')
if (-not $managerMatch.Success) { throw "Unexpected network manager ID: $networkManagerId" }
$managerGroup = $managerMatch.Groups['rg'].Value
$managerName = $managerMatch.Groups['name'].Value

do {
  $pending = [System.Collections.Generic.List[string]]::new()
  foreach ($deploymentType in @('Connectivity', 'SecurityAdmin', 'Routing')) {
    # az network manager list-deploy-status rejects 'Routing' on current CLI builds, so query ARM directly.
    $statusUri = "https://management.azure.com$networkManagerId/listDeploymentStatus?api-version=2024-05-01"
    $bodyFile = New-TemporaryFile
    try {
      # PowerShell mangles inline JSON quoting for az, so pass the body via file.
      @{ regions = @((Get-OutputValue 'location')); deploymentTypes = @($deploymentType) } | ConvertTo-Json -Compress | Set-Content -Path $bodyFile -Encoding ascii -NoNewline
      $status = az rest --method post --uri $statusUri --body "@$bodyFile" --headers 'Content-Type=application/json' --output json --only-show-errors | ConvertFrom-Json
    }
    finally {
      Remove-Item $bodyFile -ErrorAction SilentlyContinue
    }
    $succeeded = @($status.value | Where-Object { $_.deploymentStatus -match '^(?i)(Deployed|Succeeded)$' })
    if ($LASTEXITCODE -ne 0 -or $succeeded.Count -eq 0) { $pending.Add($deploymentType) }
  }
  if ($pending.Count -eq 0) { break }
  if ((Get-Date) -ge $deadline) { throw "Timed out waiting for AVNM deployment types: $($pending -join ', ')" }
  Write-Host "Waiting for $($pending.Count) AVNM deployment(s) to reach Succeeded..."
  Start-Sleep -Seconds $PollSeconds
} while ($true)

# Dynamic policy membership is eventually consistent. Resource Graph exposes a
# membership extension under each VNet when policy evaluation has converged.
$expectedVnets = @($vnetIds.hub) + @($vnetIds.workloads.Values)
do {
  $query = @"
networkresources
| where type =~ 'microsoft.network/networkgroupmemberships'
| project id, properties
"@
  $membershipResult = az graph query --graph-query $query --first 1000 --output json --only-show-errors | ConvertFrom-Json
  if ($LASTEXITCODE -ne 0) { throw 'Azure Resource Graph membership query failed.' }

  $missing = [System.Collections.Generic.List[string]]::new()
  foreach ($vnetId in $expectedVnets) {
    $membership = @($membershipResult.data | Where-Object { $_.id.StartsWith($vnetId, 'OrdinalIgnoreCase') })
    $membershipJson = $membership | ConvertTo-Json -Depth 20 -Compress
    if ($membershipJson -notmatch [regex]::Escape($networkGroupIds.managed)) { $missing.Add("$vnetId -> managed") }
    if ($vnetId -ne $vnetIds.hub -and $membershipJson -notmatch [regex]::Escape($networkGroupIds.workloads)) {
      $missing.Add("$vnetId -> workloads")
    }
  }
  if ($missing.Count -eq 0) { break }
  if ((Get-Date) -ge $deadline) {
    throw "Timed out waiting for dynamic membership: $($missing -join ', ')"
  }
  Write-Host "Waiting for $($missing.Count) dynamic network-group membership(s)..."
  Start-Sleep -Seconds $PollSeconds
} while ($true)

# Effective connectivity and security calls confirm the committed goal state is
# visible on every VNet, not only successful at the Network Manager resource.
foreach ($vnetId in $expectedVnets) {
  $vnetMatch = [regex]::Match($vnetId, '/resourceGroups/(?<rg>[^/]+)/providers/Microsoft.Network/virtualNetworks/(?<name>[^/]+)', 'IgnoreCase')
  if (-not $vnetMatch.Success) { throw "Unexpected VNet ID: $vnetId" }
  $vnetGroup = $vnetMatch.Groups['rg'].Value
  $vnetName = $vnetMatch.Groups['name'].Value

  $connectivity = az network manager list-effective-connectivity-config --resource-group $vnetGroup --virtual-network-name $vnetName --output json --only-show-errors | ConvertFrom-Json
  $connectivityJson = $connectivity | ConvertTo-Json -Depth 20 -Compress
  if ($LASTEXITCODE -ne 0 -or $connectivityJson -notmatch [regex]::Escape($configurationIds.connectivity)) {
    throw "Connectivity configuration is not effective on $vnetId."
  }

  if ($vnetId -ne $vnetIds.hub) {
    $security = az network manager list-effective-security-admin-rule --resource-group $vnetGroup --virtual-network-name $vnetName --output json --only-show-errors | ConvertFrom-Json
    $securityJson = $security | ConvertTo-Json -Depth 30 -Compress
    if ($LASTEXITCODE -ne 0 -or $securityJson -notmatch [regex]::Escape($configurationIds.security)) {
      throw "Security admin configuration is not effective on $vnetId."
    }
    foreach ($ruleName in @('always-allow-management-ssh', 'deny-inbound-internet', 'deny-outbound-smb')) {
      if ($securityJson -notmatch [regex]::Escape($ruleName)) { throw "Effective security rules on $vnetName do not include $ruleName." }
    }
  }
}

if (-not $SkipTrafficTests) {
  $probeIps = Get-OutputValue 'probe_private_ip_addresses'
  $probeResources = Get-OutputValue 'probe_resource_ids'
  if ($probeIps.Count -lt 2) { throw 'Traffic tests require at least two probe VMs.' }

  $workloads = @($probeIps.Keys | Sort-Object)
  $sourceName = $workloads[0]
  $targetName = $workloads[1]
  $sourceVmId = $probeResources[$sourceName].vm
  $sourceNicId = $probeResources[$sourceName].nic
  $sourceIp = $probeIps[$sourceName]
  $targetIp = $probeIps[$targetName]

  $sourceMatch = [regex]::Match($sourceVmId, '/resourceGroups/(?<rg>[^/]+)/providers/Microsoft.Compute/virtualMachines/(?<name>[^/]+)', 'IgnoreCase')
  $nicName = ($sourceNicId -split '/')[-1]
  $nextHop = az network watcher show-next-hop --resource-group $sourceMatch.Groups['rg'].Value --vm $sourceMatch.Groups['name'].Value --nic $nicName --source-ip $sourceIp --dest-ip $targetIp --query nextHopType --output tsv --only-show-errors
  if ($LASTEXITCODE -ne 0) { throw 'Network Watcher next-hop test failed.' }
  if ($ExpectedTopology -eq 'HubAndSpoke' -and $nextHop -ne 'VirtualAppliance') {
    throw "Hub-spoke workload traffic should use the firewall, but next hop is $nextHop."
  }
  if ($ExpectedTopology -eq 'Mesh' -and $nextHop -eq 'VirtualAppliance') {
    throw 'Mesh workload traffic still uses the firewall instead of a direct AVNM route.'
  }

  $connection = az network watcher test-connectivity --source-resource $sourceVmId --dest-address $targetIp --dest-port 8080 --protocol Tcp --output json --only-show-errors | ConvertFrom-Json
  if ($LASTEXITCODE -ne 0 -or $connection.connectionStatus -ne 'Reachable') {
    throw "TCP/8080 from $sourceName to $targetName was not reachable."
  }

  $routes = az network nic show-effective-route-table --ids $sourceNicId --output json --only-show-errors | ConvertFrom-Json
  if ($LASTEXITCODE -ne 0) { throw 'Unable to read the probe NIC effective route table.' }
  $routeJson = $routes | ConvertTo-Json -Depth 20 -Compress
  $firewallIp = (Get-OutputValue 'firewall').private_ip_address
  foreach ($prefix in @('0.0.0.0/0', '10.0.0.0/8')) {
    if ($routeJson -notmatch [regex]::Escape($prefix) -or $routeJson -notmatch [regex]::Escape($firewallIp)) {
      throw "The effective route table does not expose $prefix through firewall $firewallIp."
    }
  }

  # Data-path convergence can lag the control plane, so retry inside the VM.
  $httpsScript = "for i in 1 2 3 4; do curl --fail --silent --show-error --max-time 30 https://www.microsoft.com >/dev/null && echo HTTPS_OK && exit 0; sleep 15; done; echo HTTPS_FAILED"
  # Join run-command output: -notmatch on a string array filters lines instead of returning a boolean.
  $https = @(az vm run-command invoke --ids $sourceVmId --command-id RunShellScript --scripts $httpsScript --query 'value[0].message' --output tsv --only-show-errors) -join "`n"
  if ($LASTEXITCODE -ne 0 -or $https -notmatch 'HTTPS_OK') { throw 'Approved HTTPS egress did not succeed through Azure Firewall.' }

  $smbScript = "if timeout 10 bash -c '</dev/tcp/1.1.1.1/445' 2>/dev/null; then echo SMB_OPEN; else echo SMB_BLOCKED; fi"
  $smb = @(az vm run-command invoke --ids $sourceVmId --command-id RunShellScript --scripts $smbScript --query 'value[0].message' --output tsv --only-show-errors) -join "`n"
  if ($LASTEXITCODE -ne 0 -or $smb -notmatch 'SMB_BLOCKED' -or $smb -match 'SMB_OPEN') { throw 'Outbound TCP/445 was not centrally denied.' }
}

Write-Host "Live control-plane validation passed for $ExpectedTopology."
