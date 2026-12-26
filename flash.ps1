# XIAO ESP32C6 に、固まりにくくしたThread RCPファームを書き込む（Windows）
# 使い方: flash.bat をダブルクリック。ポートを指定するときは .\flash.ps1 COM5
param([string]$Port)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
function Die($m) { Write-Host "x $m" -ForegroundColor Red; exit 1 }
$bin = 'firmware\xiao-esp32c6-ot-rcp.bin'

$want = ((Get-Content -LiteralPath 'firmware\SHA256SUMS' -TotalCount 1) -split '\s+')[0]
$got = (Get-FileHash -LiteralPath $bin -Algorithm SHA256).Hash
if ($got -ne $want) { Die 'ファームのハッシュが一致しません。ダウンロードし直してください（何も書き込んでいません）' }
Write-Host 'OK ファームのハッシュを確認'

if (-not $Port) {
  # ESP32-C6内蔵のUSB Serial/JTAG (VID 303A / PID 1001) だけを探す
  $found = @(Get-CimInstance Win32_PnPEntity | Where-Object { $_.DeviceID -like 'USB\VID_303A&PID_1001*' -and $_.Name -match '\((COM\d+)\)' } |
    ForEach-Object { [regex]::Match($_.Name, '\((COM\d+)\)').Groups[1].Value })
  if ($found.Count -eq 0) { Die 'XIAOが見つかりません。データ通信対応のケーブルか確かめ、だめならBOOTボタンを押したまま挿し直してください' }
  if ($found.Count -gt 1) { Die "候補が複数あります。XIAO以外を外すか、ポートを指定してください: $($found -join ', ')" }
  $Port = $found[0]
}
if ($Port -notmatch '^COM\d+$') { Die 'ポートは COM5 のように指定してください' }
Write-Host "OK 書き込み先: $Port"
Write-Host @'

  ・対象は Seeed Studio XIAO ESP32C6 だけです。ほかの基板には使わないでください
  ・XIAOの中身はすべて消え、Thread RCPファームに置き換わります

'@
if ((Read-Host '書き込むなら yes と入力') -ne 'yes') { Die '中止しました（何も書き込んでいません）' }

$esptool = '.venv\Scripts\esptool.exe'
if (-not (Test-Path -LiteralPath $esptool)) {
  Write-Host '書き込みツール(esptool)を用意しています…'
  $py = foreach ($c in 'py', 'python') { if (Get-Command $c -ErrorAction SilentlyContinue) { $c; break } }
  if (-not $py) { Die 'Pythonがありません。https://www.python.org/ から入れてください' }
  & $py -m venv .venv
  if ($LASTEXITCODE) { Die 'Pythonの準備に失敗しました' }
  & '.venv\Scripts\python.exe' -m pip install -q 'esptool>=5,<6'
  if ($LASTEXITCODE) { Die 'esptoolを入れられません。ネット接続を確かめてください' }
}
& $esptool --chip esp32c6 --port $Port --baud 460800 --after hard-reset write-flash --erase-all 0x0 $bin
if ($LASTEXITCODE) { Die '書き込みに失敗しました。USBを抜き、BOOTボタンを押したまま挿し直して、もう一度実行してください' }
Write-Host "`nOK 書き込み完了。XIAOをOTBRのマシンに挿し直してください" -ForegroundColor Green
