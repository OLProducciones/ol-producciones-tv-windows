# Instalador de Ol Producciones TV para Windows 1.15. Instalación automática, sin preguntas.
$ErrorActionPreference = 'Stop'
$Nombre = 'Ol Producciones TV'
$Origen = $PSScriptRoot
$Dest = Join-Path (Join-Path $env:LOCALAPPDATA 'Programs') $Nombre
$Log = Join-Path $env:TEMP 'OlProduccionesTV-instalacion.log'
function Registro($t) { Add-Content -Path $Log -Value ("{0} {1}" -f (Get-Date -Format 's'), $t) }
try {
    Registro "Inicio. Destino $Dest"
    Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*OlProduccionesTV*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    $esActualizacion = Test-Path (Join-Path $Dest 'tv.html')
    New-Item -ItemType Directory -Force -Path $Dest | Out-Null
    foreach ($f in @('tv.html', 'catalog.js', 'hls.min.js', 'Comprobar-Actualizacion.ps1', 'Lanzar.vbs', 'LICENCIA.txt', 'version.txt', 'Desinstalar.ps1')) {
        $o = Join-Path $Origen $f
        if (Test-Path $o) { try { Copy-Item $o $Dest -Force } catch { Registro ("No se pudo copiar $f: " + $_.Exception.Message) } }
    }
    try {
    $sh = New-Object -ComObject WScript.Shell
    $carpetaInicio = Join-Path ([Environment]::GetFolderPath('Programs')) $Nombre
    New-Item -ItemType Directory -Force -Path $carpetaInicio | Out-Null
    $ico = ''
    foreach ($ruta in @((Join-Path $carpetaInicio "$Nombre.lnk"), (Join-Path ([Environment]::GetFolderPath('Desktop')) "$Nombre.lnk"))) {
        $a = $sh.CreateShortcut($ruta)
        $a.TargetPath = 'wscript.exe'
        $a.Arguments = '"' + (Join-Path $Dest 'Lanzar.vbs') + '"'
        $a.WorkingDirectory = $Dest
        $a.Description = "$Nombre - creado por Osvaldo Luis Ortiz Martínez"
        $a.Save()
    }
    $des = $sh.CreateShortcut((Join-Path $carpetaInicio "Desinstalar $Nombre.lnk"))
    $des.TargetPath = 'powershell.exe'
    $des.Arguments = '-NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $Dest 'Desinstalar.ps1') + '"'
    $des.Save()

    # Comprobación de actualizaciones cada 90 minutos aunque la app esté cerrada
    } catch { Registro ("Aviso accesos directos: " + $_.Exception.Message) }
    try {
    $accion = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ + (Join-Path $Dest 'Comprobar-Actualizacion.ps1') + """"
    & schtasks.exe /create /f /tn "Ol Producciones TV actualizacion" /tr $accion /sc minute /mo 90 /it 2>&1 | Out-Null
    Registro "Tarea programada creada"
    } catch { Registro ("Aviso tarea programada: " + $_.Exception.Message) }

    # Abrir la app al terminar (la bienvenida suena sola)
    try { if (-not $esActualizacion) { Start-Process -FilePath 'wscript.exe' -ArgumentList ('"' + (Join-Path $Dest 'Lanzar.vbs') + '"') -WorkingDirectory $Dest } } catch { Registro ("Aviso al abrir: " + $_.Exception.Message) }
    exit 0
} catch {
    Registro ("ERROR: " + $_.Exception.Message)
    exit 1
}
