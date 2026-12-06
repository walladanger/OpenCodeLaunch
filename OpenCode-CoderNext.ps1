# Launch OpenCode Desktop with LM Studio + Qwen3-Coder-Next 80B Abliterated
$log='D:\DEBUGGING LOGS\OpenCode Launchers\coder-next.log'; New-Item -ItemType Directory (Split-Path $log) -Force | Out-Null
$f='D:\MODELS\mradermacher\Huihui-Qwen3-Coder-Next-abliterated-GGUF\Huihui-Qwen3-Coder-Next-abliterated.Q4_K_M.gguf'
Add-Type -AssemblyName PresentationFramework
if(-not (Test-Path $f) -or (gi $f).Length -lt 48487032960){ [System.Windows.MessageBox]::Show('Coder-Next model is not fully downloaded yet.','OpenCode - Coder Next') | Out-Null; exit 1 }
if(Get-Process strata -ea 0){ $r=[System.Windows.MessageBox]::Show('Strata is using the 3090s. Stop Strata so Coder-Next can load?','OpenCode - Coder Next','YesNo'); if($r -eq 'Yes'){ Get-Process strata,strata-vision -ea 0 | Stop-Process -Force; Start-Sleep 3 } }
& 'C:\Users\Warwick\.lmstudio\bin\lms.exe' server start 2>&1 | Add-Content $log
$loaded = & 'C:\Users\Warwick\.lmstudio\bin\lms.exe' ps 2>&1 | Out-String
if($loaded -notmatch 'huihui-ai_qwen3-coder-next-abliterated'){ & 'C:\Users\Warwick\.lmstudio\bin\lms.exe' load $f --identifier huihui-ai_qwen3-coder-next-abliterated --context-length 65536 --gpu max -y 2>&1 | Add-Content $log }
$env:OPENCODE_CONFIG_CONTENT='{"model":"lmstudio/huihui-ai_qwen3-coder-next-abliterated"}'
"$(Get-Date) launching" | Add-Content $log
Start-Process 'C:\Users\Warwick\AppData\Local\Programs\@opencode-aidesktop\OpenCode.exe'
