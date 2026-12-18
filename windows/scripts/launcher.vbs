' Open as Vault for Obsidian
' Starts open-vault.ps1 with no console window flashing on screen.
' Usage: wscript.exe launcher.vbs "C:\path\to\folder"

Option Explicit

Dim fso, shell, scriptDir, target, command

If WScript.Arguments.Count = 0 Then WScript.Quit 1

Set fso = CreateObject("Scripting.FileSystemObject")
Set shell = CreateObject("WScript.Shell")

scriptDir = fso.GetParentFolderName(WScript.ScriptFullName)
target = WScript.Arguments(0)

' A trailing backslash before the closing quote would escape the quote,
' so "D:\" is passed on as "D:\\".
If Right(target, 1) = "\" Then target = target & "\"

command = "powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden" & _
          " -File """ & scriptDir & "\open-vault.ps1"" """ & target & """"

shell.Run command, 0, False
