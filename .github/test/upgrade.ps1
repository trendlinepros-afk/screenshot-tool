param([string]$Scenario)
$ErrorActionPreference='Stop'
$fail=0
function Check($n,$ok){ if($ok){"PASS $n"}else{"FAIL $n";$script:fail++} }
$guid='c92151ea-d840-5583-824a-78bfe19872fd'; $new='83ed3edb-33a0-557f-9d03-0648fc060720'
$un='HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall'
$oldDir="$env:LOCALAPPDATA\Programs\zirtola-shot"; $newDir="$env:LOCALAPPDATA\Programs\screenshot-tool"
$cache="$env:LOCALAPPDATA\zirtola-shot-updater"
function InstallOld { Start-Process .\old.exe -ArgumentList '/S' -Wait
  Start-Process "$oldDir\Zirtola Shot.exe"; Start-Sleep 12 }
function RunNew { New-Item -ItemType Directory -Force "$cache\pending" | Out-Null
  Copy-Item (Get-Item release\ScreenshotTool-Setup-*.exe) "$cache\pending\setup.exe"
  $p=Start-Process "$cache\pending\setup.exe" -ArgumentList '--updated','--force-run' -PassThru
  if(-not $p.WaitForExit(180000)){ "installer HUNG"; $script:fail++; $p.Kill() } ; "exit $($p.ExitCode)"; Start-Sleep 12 }
function RunKeys { (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run').PSObject.Properties | ? Name -notlike 'PS*' | % { "$($_.Name) = $($_.Value)" } }

if($Scenario -eq "A"){
"=== A: normal upgrade with old app running"
InstallOld
Check 'precondition: old installed+running' ((Test-Path "$oldDir\Zirtola Shot.exe") -and (Get-Process 'Zirtola Shot' -ea 0))
"Run keys before:"; RunKeys
Check 'precondition: old run key' ("$(RunKeys)" -like '*electron.app.Zirtola Shot*')
Set-Content "$env:APPDATA\Zirtola Shot\settings.json" '{"autoSaveFolder":"C:\\Shots","copyAlsoSave":true,"hotkeyScreenshot":"Ctrl+Shift+9","launchOnStartup":true}'
RunNew
Get-ChildItem $oldDir -Recurse -Force -ea 0 | % FullName
Check 'old folder gone' (-not (Test-Path $oldDir))
Check 'old uninstall entry gone' (-not (Test-Path "$un\$guid"))
Check 'old install key gone' (-not (Test-Path "HKCU:\Software\$guid"))
Check 'old process gone' (-not (Get-Process 'Zirtola Shot' -ea 0))
Check 'new exe installed' (Test-Path "$newDir\Screenshot Tool.exe")
Check 'new process running' ([bool](Get-Process 'Screenshot Tool' -ea 0))
(Get-ItemProperty "$un\$new") | fl DisplayName,DisplayVersion,Publisher,UninstallString
"Run keys after:"; RunKeys
Check 'run key replaced' (("$(RunKeys)" -notlike '*Zirtola*') -and ("$(RunKeys)" -like '*Screenshot Tool.exe*'))
$lnk=Get-ChildItem ([Environment]::GetFolderPath('Desktop')),([Environment]::GetFolderPath('Programs')) -Recurse -Filter *.lnk | % FullName; $lnk
Check 'shortcuts replaced' (-not ($lnk -like '*Zirtola*') -and (@($lnk -like '*Screenshot Tool*').Count -eq 2))
$s=Get-Content "$env:APPDATA\Screenshot Tool\settings.json" -Raw; $s
Check 'settings migrated' ($s -like '*C:\\Shots*' -and $s -like '*Ctrl+Shift+9*')
"cache after first launch: $(Test-Path $cache)"
Stop-Process -Name 'Screenshot Tool' -Force; Start-Sleep 2
Start-Process "$newDir\Screenshot Tool.exe" -ArgumentList '--remote-debugging-port=9222'; Start-Sleep 12
Check 'old updater cache gone after second launch' (-not (Test-Path $cache))
node .github/test/bridge.js; Check 'renderer bridge works' ($LASTEXITCODE -eq 0)
"Leftovers named zirtola:"; Get-ChildItem $env:LOCALAPPDATA,$env:APPDATA,"$env:LOCALAPPDATA\Programs" -Filter *zirtola* | % FullName
Stop-Process -Name 'Screenshot Tool' -Force; Start-Sleep 2
Start-Process "$newDir\Uninstall Screenshot Tool.exe" -ArgumentList '/S','/currentuser' -Wait; Start-Sleep 8
Check 'new uninstalls cleanly' (-not (Test-Path "$newDir\Screenshot Tool.exe"))
}
if($Scenario -eq "B"){
"=== B: another program shares the old folder"
InstallOld
Copy-Item C:\Windows\System32\whoami.exe "$oldDir\Other App.exe"
RunNew
Check 'other app untouched' (Test-Path "$oldDir\Other App.exe")
Check 'new installed' (Test-Path "$newDir\Screenshot Tool.exe")
Check 'old not started at login' ("$(RunKeys)" -notlike '*Zirtola*')
}
"FAILURES: $fail"; exit $fail
