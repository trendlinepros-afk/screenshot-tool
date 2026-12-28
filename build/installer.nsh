# Upgrade path from releases before 0.3.0, which had a different app id and
# product name. Windows sees those as a separate program, so without this the
# old copy would stay installed, start at login and compete for the hotkey.
# LEGACY_GUID is the UUIDv5 electron-builder derived from the old app id.
!define LEGACY_GUID "c92151ea-d840-5583-824a-78bfe19872fd"
!define LEGACY_NAME "Zirtola Shot"
!define LEGACY_UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${LEGACY_GUID}"

!ifndef BUILD_UNINSTALLER
Function removeLegacyInstall
  Push $R0
  Push $R1
  Push $R2
  Push $R3
  Push $R4

  # Only ever touch an entry that is really the old version of this app.
  ReadRegStr $R0 HKCU "${LEGACY_UNINSTALL_KEY}" "DisplayName"
  StrLen $R1 "${LEGACY_NAME}"
  StrCpy $R0 $R0 $R1
  StrCmp $R0 "${LEGACY_NAME}" 0 done
  ReadRegStr $R4 HKCU "Software\${LEGACY_GUID}" "InstallLocation"
  StrCmp $R4 "" done
  StrCmp $R4 $INSTDIR done

  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "electron.app.${LEGACY_NAME}"
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run" "electron.app.${LEGACY_NAME}"

  IfFileExists "$R4\Uninstall ${LEGACY_NAME}.exe" 0 done

  # The old uninstaller deletes its whole folder. If another program was
  # installed into the same folder, leave everything where it is.
  FindFirst $R0 $R1 "$R4\*.exe"
  loop:
    StrCmp $R1 "" exclusive
    StrCmp $R1 "${LEGACY_NAME}.exe" next
    StrCmp $R1 "Uninstall ${LEGACY_NAME}.exe" next
    FindClose $R0
    Goto done
  next:
    FindNext $R0 $R1
    Goto loop

  exclusive:
  FindClose $R0
  # Run a copy, since the original sits in the folder being deleted. It closes
  # the old app if needed and removes its shortcuts and registry entries.
  # Settings are kept; the app imports them on first launch.
  InitPluginsDir
  CopyFiles /SILENT "$R4\Uninstall ${LEGACY_NAME}.exe" "$PLUGINSDIR\legacy-uninstaller.exe"
  StrCpy $R2 0
  retry:
    IntOp $R2 $R2 + 1
    # ExecWait only ever sets the error flag, and the registry deletes above
    # set it when a value does not exist.
    ClearErrors
    ExecWait '"$PLUGINSDIR\legacy-uninstaller.exe" /S /KEEP_APP_DATA /currentuser --updated _?=$R4' $R3
    IfErrors done
    StrCmp $R3 0 removed
    IntCmp $R2 5 done 0 done
    Sleep 1000
    Goto retry

  removed:
  # The uninstaller ran with this as its working directory, so Windows kept the
  # folder itself. No /r: this only succeeds if it is empty.
  RMDir "$R4"

  done:
  ClearErrors
  Pop $R4
  Pop $R3
  Pop $R2
  Pop $R1
  Pop $R0
FunctionEnd
!endif

!macro customInstall
  Call removeLegacyInstall
!macroend
