# Launch OpenCode Desktop with Strata + Qwen3.8 Flash Next
# Auto-starts Strata (saved profile launch-iq3_s-128k, same as the last run) if http://127.0.0.1:8080/v1 is not up.
param([switch]$Worker,[int]$MaxWaitSec=300)
$log='D:\DEBUGGING LOGS\OpenCode Launchers\strata.log'; New-Item -ItemType Directory (Split-Path $log) -Force | Out-Null
$api='http://127.0.0.1:8080/v1/models'
$strata="$env:LOCALAPPDATA\Strata\terminal\current\bin\strata.cmd"
$strataProfile='launch-iq3_s-128k'
function Log($m){ $l="$(Get-Date -f 'yyyy-MM-dd HH:mm:ss') $m"; Add-Content $log $l; if($Worker){Write-Host $l} }
function Up { try { Invoke-RestMethod $api -TimeoutSec 5 | Out-Null; $true } catch { $false } }
function Start-OpenCode {
  $env:OPENCODE_CONFIG_CONTENT='{"model":"strata/qwen3.8-flash-next-iq3_s"}'
  Log 'launching OpenCode'
  Start-Process 'C:\Users\Warwick\AppData\Local\Programs\@opencode-aidesktop\OpenCode.exe'
}
if(-not $Worker){
  if(Up){ Log 'Strata already up'; Start-OpenCode; exit 0 }
  # Strata down: show progress in a Desktop Bot console that runs this script in worker mode
  Log 'Strata not responding; opening Desktop Bot console to start it'
  $cmd="& '$PSCommandPath' -Worker -MaxWaitSec $MaxWaitSec; exit"
  & 'C:\Tools\BotConsole\BotConsole.ps1' -Name 'Desktop Bot' -Shell powershell -Command $cmd
  exit 0
}
# ---- worker (visible) ----
$Host.UI.RawUI.WindowTitle='Desktop Bot'
if(Up){ Log 'Strata already up'; Start-OpenCode; exit 0 }
Log "Starting Strata: strata runtime start --profile $strataProfile"
Start-Process -FilePath $strata -ArgumentList 'runtime','start','--profile',$strataProfile -WindowStyle Hidden `
  -RedirectStandardOutput "$env:TEMP\strata-start.out.log" -RedirectStandardError "$env:TEMP\strata-start.err.log"
$t0=Get-Date
while(-not (Up)){
  $e=[int]((Get-Date)-$t0).TotalSeconds
  if($e -ge $MaxWaitSec){ break }
  Write-Progress -Activity 'Waiting for Strata (model loading)' -Status "$e s / $MaxWaitSec s" -PercentComplete ([math]::Min(100,$e*100/$MaxWaitSec))
  if($e % 30 -lt 3){ Log "waiting... ${e}s" }
  Start-Sleep 3
}
Write-Progress -Activity 'Waiting for Strata' -Completed
if(Up){ Log "Strata up after $([int]((Get-Date)-$t0).TotalSeconds)s"; Start-OpenCode; Start-Sleep 3; exit 0 }
Log "Strata NOT up after ${MaxWaitSec}s - launching OpenCode anyway (Strata keeps loading in background). See $env:LOCALAPPDATA\Strata\launch\iq3_s-128k.engine.log"
Start-OpenCode
Read-Host 'Strata still loading. Press Enter to close'

