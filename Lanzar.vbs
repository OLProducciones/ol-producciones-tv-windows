Set fso = CreateObject("Scripting.FileSystemObject")
Set sh = CreateObject("WScript.Shell")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
edge = ""
rutas = Array(sh.ExpandEnvironmentStrings("%ProgramFiles(x86)%") & "\Microsoft\Edge\Application\msedge.exe", sh.ExpandEnvironmentStrings("%ProgramFiles%") & "\Microsoft\Edge\Application\msedge.exe", sh.ExpandEnvironmentStrings("%LOCALAPPDATA%") & "\Microsoft\Edge\Application\msedge.exe")
For Each r In rutas
  If edge = "" Then
    If fso.FileExists(r) Then edge = r
  End If
Next
If edge = "" Then
  MsgBox "Ol Producciones TV necesita Microsoft Edge, que viene con Windows 10 y 11.", 16, "Ol Producciones TV"
  WScript.Quit
End If
perfil = sh.ExpandEnvironmentStrings("%APPDATA%") & "\OlProduccionesTV\perfil"
url = "file:///" & Replace(dir, "\", "/") & "/tv.html"
sh.Run """" & edge & """ --app=""" & url & """ --user-data-dir=""" & perfil & """ --disable-web-security --autoplay-policy=no-user-gesture-required --no-first-run --disable-features=Translate", 1, False
