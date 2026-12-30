param(
  [Parameter(Mandatory = $true)]
  [ValidateSet('ON', 'OFF', 'STATUS')]
  [string]$Action,
  [string]$Target,
  [string]$ConfigPath
)

$ErrorActionPreference = 'Stop'
if (-not $ConfigPath) { $ConfigPath = Join-Path $PSScriptRoot 'wifi-client.json' }
$config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
if (-not $Target) { $Target = [string]$config.host }
if (-not $Target) { throw 'Wi-Fi device address is not configured.' }
if (-not $config.key -or -not $config.port) { throw 'Wi-Fi client configuration is incomplete.' }

$path = $Action.ToLowerInvariant()
$uri = [System.UriBuilder]::new('http', $Target, [int]$config.port, "/api/v1/$path").Uri
$method = if ($Action -eq 'STATUS') { 'Get' } else { 'Post' }
$response = Invoke-WebRequest -Uri $uri -Method $method -Headers @{ 'X-Relay-Key' = [string]$config.key } -UseBasicParsing -TimeoutSec 5
$data = $response.Content | ConvertFrom-Json
if ($data.id -ne 'gpio4-relay-v2' -or $data.state -notin @('on', 'off')) {
  throw 'Unexpected response from Wi-Fi device.'
}
$state = $data.state.ToUpperInvariant()
if ($Action -ne 'STATUS' -and $state -ne $Action) {
  throw "Unexpected outlet state: $state"
}
Write-Output "STATE $state"
