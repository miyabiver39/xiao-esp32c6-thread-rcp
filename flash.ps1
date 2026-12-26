# Flash the Thread RCP firmware to a Seeed Studio XIAO ESP32C6 (Windows)
# Usage: double-click flash.bat.   To choose the port: .\flash.bat COM5
# Messages are in Japanese on Japanese Windows and in English otherwise.
# To choose: .\flash.bat -Lang en  /  .\flash.bat -Lang ja
param([string]$Port, [ValidateSet('', 'en', 'ja')][string]$Lang = '')
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$ja = if ($Lang) { $Lang -eq 'ja' } else { (Get-UICulture).Name -like 'ja*' }
function Msg($en, $jaText) { if ($ja) { $jaText } else { $en } }
function Die($en, $jaText) { Write-Host "x $(Msg $en $jaText)" -ForegroundColor Red; exit 1 }
$bin = 'firmware\xiao-esp32c6-ot-rcp.bin'

$want = ((Get-Content -LiteralPath 'firmware\SHA256SUMS' -TotalCount 1) -split '\s+')[0]
$got = (Get-FileHash -LiteralPath $bin -Algorithm SHA256).Hash
if ($got -ne $want) {
  Die 'The firmware hash does not match. Download the kit again. (Nothing was written.)' 'ファームのハッシュが一致しません。ダウンロードし直してください（何も書き込んでいません）'
}
Write-Host "OK $(Msg 'Firmware hash verified' 'ファームのハッシュを確認')"

if (-not $Port) {
  # Look only for the built-in USB Serial/JTAG port (VID 303A / PID 1001)
  $found = @(Get-CimInstance Win32_PnPEntity | Where-Object { $_.DeviceID -like 'USB\VID_303A&PID_1001*' -and $_.Name -match '\((COM\d+)\)' } |
    ForEach-Object { [regex]::Match($_.Name, '\((COM\d+)\)').Groups[1].Value })
  if ($found.Count -eq 0) {
    Die 'No XIAO was found. Check that the USB cable carries data. If it still fails, hold the BOOT button while plugging the board in.' 'XIAOが見つかりません。データ通信対応のケーブルか確かめ、だめならBOOTボタンを押したまま挿し直してください'
  }
  if ($found.Count -gt 1) {
    Die "More than one candidate was found. Unplug the other boards or pass the port: $($found -join ', ')" "候補が複数あります。XIAO以外を外すか、ポートを指定してください: $($found -join ', ')"
  }
  $Port = $found[0]
}
if ($Port -notmatch '^COM\d+$') { Die 'Give the port in the form COM5.' 'ポートは COM5 のように指定してください' }
Write-Host "OK $(Msg 'Port' '書き込み先'): $Port"
Write-Host ''
Write-Host (Msg '  - For the Seeed Studio XIAO ESP32C6 only. Do not use it on other boards.' '  ・対象は Seeed Studio XIAO ESP32C6 だけです。ほかの基板には使わないでください')
Write-Host (Msg '  - Everything on the XIAO will be erased and replaced with the Thread RCP firmware.' '  ・XIAOの中身はすべて消え、Thread RCPファームに置き換わります')
Write-Host ''
if ((Read-Host (Msg 'Type yes to flash' '書き込むなら yes と入力')) -ne 'yes') { Die 'Cancelled. (Nothing was written.)' '中止しました（何も書き込んでいません）' }

$esptool = '.venv\Scripts\esptool.exe'
if (-not (Test-Path -LiteralPath $esptool)) {
  Write-Host (Msg 'Preparing the flashing tool (esptool)...' '書き込みツール(esptool)を用意しています…')
  $py = foreach ($c in 'py', 'python') { if (Get-Command $c -ErrorAction SilentlyContinue) { $c; break } }
  if (-not $py) { Die 'Python was not found. Install it from https://www.python.org/' 'Pythonがありません。https://www.python.org/ から入れてください' }
  & $py -m venv .venv
  if ($LASTEXITCODE) { Die 'Could not set up Python.' 'Pythonの準備に失敗しました' }
  & '.venv\Scripts\python.exe' -m pip install -q 'esptool>=5,<6'
  if ($LASTEXITCODE) { Die 'Could not install esptool. Check your internet connection.' 'esptoolを入れられません。ネット接続を確かめてください' }
}
& $esptool --chip esp32c6 --port $Port --baud 460800 --after hard-reset write-flash --erase-all 0x0 $bin
if ($LASTEXITCODE) {
  Die 'Flashing failed. Unplug the board, hold the BOOT button while plugging it back in, and run this again.' '書き込みに失敗しました。USBを抜き、BOOTボタンを押したまま挿し直して、もう一度実行してください'
}
Write-Host ''
Write-Host "OK $(Msg 'Flashing complete. Plug the XIAO back into your OTBR machine.' '書き込み完了。XIAOをOTBRのマシンに挿し直してください')" -ForegroundColor Green
