Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$ErrorActionPreference = 'Stop'
$controller = Join-Path $PSScriptRoot 'relay-control.ps1'
$wifiController = Join-Path $PSScriptRoot 'relay-wifi-control.ps1'
$wifiConfigPath = Join-Path $PSScriptRoot 'wifi-client.json'
if (-not (Test-Path -LiteralPath $controller)) {
  [System.Windows.Forms.MessageBox]::Show('制御スクリプトが見つかりません。', 'GPIO4 コンセント制御') | Out-Null
  exit 1
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'GPIO4 コンセント制御'
$form.ClientSize = New-Object System.Drawing.Size(480, 335)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.MinimizeBox = $true
$form.Font = New-Object System.Drawing.Font('Yu Gothic UI', 10)

$title = New-Object System.Windows.Forms.Label
$title.Text = 'コンセントの状態'
$title.Location = New-Object System.Drawing.Point(20, 16)
$title.AutoSize = $true
$form.Controls.Add($title)

$status = New-Object System.Windows.Forms.Label
$status.Text = '確認中…'
$status.Location = New-Object System.Drawing.Point(20, 44)
$status.Size = New-Object System.Drawing.Size(440, 44)
$status.Font = New-Object System.Drawing.Font('Yu Gothic UI', 20, [System.Drawing.FontStyle]::Bold)
$status.ForeColor = [System.Drawing.Color]::DarkGoldenrod
$form.Controls.Add($status)

$detail = New-Object System.Windows.Forms.Label
$detail.Text = 'ESP8266 / GPIO4   コンセントON=LOW・OFF=HIGH'
$detail.Location = New-Object System.Drawing.Point(22, 91)
$detail.Size = New-Object System.Drawing.Size(440, 25)
$form.Controls.Add($detail)

$modeTitle = New-Object System.Windows.Forms.Label
$modeTitle.Text = '接続方法'
$modeTitle.Location = New-Object System.Drawing.Point(22, 120)
$modeTitle.AutoSize = $true
$form.Controls.Add($modeTitle)

$usbRadio = New-Object System.Windows.Forms.RadioButton
$usbRadio.Text = 'USB (COM11)'
$usbRadio.Location = New-Object System.Drawing.Point(22, 145)
$usbRadio.Size = New-Object System.Drawing.Size(140, 27)
$usbRadio.Checked = $true
$form.Controls.Add($usbRadio)

$wifiRadio = New-Object System.Windows.Forms.RadioButton
$wifiRadio.Text = 'Wi-Fi'
$wifiRadio.Location = New-Object System.Drawing.Point(175, 145)
$wifiRadio.Size = New-Object System.Drawing.Size(280, 27)
$wifiRadio.Enabled = (Test-Path -LiteralPath $wifiController) -and (Test-Path -LiteralPath $wifiConfigPath)
if ($wifiRadio.Enabled) {
  $wifiConfig = Get-Content -LiteralPath $wifiConfigPath -Raw | ConvertFrom-Json
  $wifiRadio.Text = "Wi-Fi ($($wifiConfig.host))"
}
$form.Controls.Add($wifiRadio)

$onButton = New-Object System.Windows.Forms.Button
$onButton.Text = 'コンセント ON'
$onButton.Location = New-Object System.Drawing.Point(20, 187)
$onButton.Size = New-Object System.Drawing.Size(138, 40)
$form.Controls.Add($onButton)

$offButton = New-Object System.Windows.Forms.Button
$offButton.Text = 'コンセント OFF'
$offButton.Location = New-Object System.Drawing.Point(171, 187)
$offButton.Size = New-Object System.Drawing.Size(138, 40)
$form.Controls.Add($offButton)

$refreshButton = New-Object System.Windows.Forms.Button
$refreshButton.Text = '状態更新'
$refreshButton.Location = New-Object System.Drawing.Point(322, 187)
$refreshButton.Size = New-Object System.Drawing.Size(138, 40)
$form.Controls.Add($refreshButton)

$errorText = New-Object System.Windows.Forms.Label
$errorText.Text = ''
$errorText.Location = New-Object System.Drawing.Point(21, 240)
$errorText.Size = New-Object System.Drawing.Size(440, 35)
$errorText.ForeColor = [System.Drawing.Color]::Firebrick
$form.Controls.Add($errorText)

$note = New-Object System.Windows.Forms.Label
$note.Text = "NC接点: 基板の電源断・再起動中は通電する可能性があります。`r`n画面を閉じても、最後に設定した状態は維持されます。"
$note.Location = New-Object System.Drawing.Point(21, 285)
$note.Size = New-Object System.Drawing.Size(440, 48)
$note.Font = New-Object System.Drawing.Font('Yu Gothic UI', 8.5)
$form.Controls.Add($note)

function Invoke-RelayAction([string]$Action) {
  $onButton.Enabled = $false
  $offButton.Enabled = $false
  $refreshButton.Enabled = $false
  $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
  $errorText.Text = ''
  try {
    $selectedController = if ($wifiRadio.Checked) { $wifiController } else { $controller }
    $response = (& $selectedController -Action $Action | Out-String).Trim()
    if ($response -eq 'STATE ON') {
      $status.Text = 'ON（通電）'
      $status.ForeColor = [System.Drawing.Color]::Firebrick
    } elseif ($response -eq 'STATE OFF') {
      $status.Text = 'OFF（遮断）'
      $status.ForeColor = [System.Drawing.Color]::ForestGreen
    } else {
      throw "予期しない応答: $response"
    }
  } catch {
    $status.Text = '状態不明'
    $status.ForeColor = [System.Drawing.Color]::DarkGoldenrod
    $errorText.Text = "通信エラー: $($_.Exception.Message)"
  } finally {
    $form.Cursor = [System.Windows.Forms.Cursors]::Default
    $onButton.Enabled = $true
    $offButton.Enabled = $true
    $refreshButton.Enabled = $true
  }
}

$onButton.Add_Click({ Invoke-RelayAction 'ON' })
$offButton.Add_Click({ Invoke-RelayAction 'OFF' })
$refreshButton.Add_Click({ Invoke-RelayAction 'STATUS' })
$usbRadio.Add_CheckedChanged({ if ($usbRadio.Checked) { Invoke-RelayAction 'STATUS' } })
$wifiRadio.Add_CheckedChanged({ if ($wifiRadio.Checked) { Invoke-RelayAction 'STATUS' } })
$form.Add_Shown({ Invoke-RelayAction 'STATUS' })
[void]$form.ShowDialog()
$form.Dispose()
