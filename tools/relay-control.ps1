param(
  [Parameter(Mandatory = $true)]
  [ValidateSet('ON', 'OFF', 'STATUS', 'WIFI')]
  [string]$Action,
  [string]$Port = 'COM11'
)

$ErrorActionPreference = 'Stop'
if ($Port -eq 'COM21') { throw 'COM21 is reserved and must not be used.' }

$serial = New-Object System.IO.Ports.SerialPort($Port, 115200, 'None', 8, 'One')
$serial.DtrEnable = $false
$serial.RtsEnable = $false
$serial.NewLine = "`n"
$serial.ReadTimeout = 500
$serial.WriteTimeout = 1000

function Read-MatchingLine([string]$pattern, [int]$seconds) {
  $deadline = [DateTime]::UtcNow.AddSeconds($seconds)
  while ([DateTime]::UtcNow -lt $deadline) {
    try {
      $line = $serial.ReadLine().Trim()
      if ($line -match $pattern) { return $line }
    } catch [System.TimeoutException] {}
  }
  throw "No response matching $pattern on $Port"
}

try {
  $serial.Open()
  Start-Sleep -Milliseconds 500
  $serial.DiscardInBuffer()
  $serial.WriteLine('ID')
  [void](Read-MatchingLine '^ID GPIO4_RELAY_V[12]$' 3)
  $serial.WriteLine($Action)
  if ($Action -eq 'WIFI') {
    Write-Output (Read-MatchingLine '^WIFI (DISCONNECTED|[0-9.]+)$' 3)
    return
  }
  $state = Read-MatchingLine '^STATE (ON|OFF)$' 3
  if ($Action -ne 'STATUS' -and $state -ne "STATE $Action") {
    throw "Unexpected relay response: $state"
  }
  Write-Output $state
} finally {
  if ($serial.IsOpen) { $serial.Close() }
  $serial.Dispose()
}
