# Busca la última versión de Ol Producciones TV para Windows y la instala sola, sin preguntas.
# Consulta ligera: lee un archivo JSON crudo del repositorio (no gasta el límite de la API de GitHub).
param([switch]$Manual)
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}
$JsonUrl = 'https://raw.githubusercontent.com/OLProducciones/ol-producciones-tv-windows/main/version-windows.json'
$Dir = $PSScriptRoot
$Version = '1.15'
try { $Version = (Get-Content (Join-Path $Dir 'version.txt') -Raw).Trim() } catch {}

function EsMasNueva($tag, $actual) {
    $a = ($tag -replace '[^0-9.]', '') -split '\.'
    $b = ($actual -replace '[^0-9.]', '') -split '\.'
    for ($i = 0; $i -lt 4; $i++) {
        $x = if ($i -lt $a.Count) { [int]$a[$i] } else { 0 }
        $y = if ($i -lt $b.Count) { [int]$b[$i] } else { 0 }
        if ($x -ne $y) { return $x -gt $y }
    }
    return $false
}

# No actualizar si el programa está abierto: si está en uso (viendo un canal), no lo interrumpimos.
if (-not $Manual) {
    try {
        $enUso = Get-CimInstance Win32_Process | Where-Object { $_.Name -like 'msedge*' -and $_.CommandLine -and $_.CommandLine -like '*tv.html*' } | Select-Object -First 1
        if ($enUso) { exit 0 }
    } catch {}
}

try {
    $info = Invoke-RestMethod -Uri $JsonUrl -Headers @{ 'User-Agent' = 'OlProduccionesTV'; 'Cache-Control' = 'no-cache' } -TimeoutSec 15
    $tag = [string]$info.version
    if (-not (EsMasNueva $tag $Version)) {
        if ($Manual) {
            Add-Type -AssemblyName System.Windows.Forms
            [void][System.Windows.Forms.MessageBox]::Show("Ya tienes la última versión, la $Version.", 'Ol Producciones TV', 'OK', 'Information')
        }
        exit 0
    }
    $url = [string]$info.url
    if (-not $url) { exit 0 }
    try { (New-Object -ComObject SAPI.SpVoice).Speak("Ol Producciones TV encontró la versión nueva $tag y la está descargando. Cuando termine, el programa se cerrará un momento y volverá a abrir solo, ya actualizado.", 0) | Out-Null } catch {}
    $destino = Join-Path $env:TEMP ([IO.Path]::GetFileName($url))
    Invoke-WebRequest -Uri $url -OutFile $destino -TimeoutSec 300 -UseBasicParsing
    if ($info.sha256) {
        $real = (Get-FileHash -Algorithm SHA256 $destino).Hash.ToLower()
        if ($real -ne ([string]$info.sha256).ToLower()) { exit 0 }
    }
    Start-Process -FilePath $destino -WindowStyle Hidden
} catch {
    if ($Manual) {
        Add-Type -AssemblyName System.Windows.Forms
        [void][System.Windows.Forms.MessageBox]::Show('No se pudo buscar actualizaciones. Revisa tu conexión a internet.', 'Ol Producciones TV', 'OK', 'Error')
    }
}
