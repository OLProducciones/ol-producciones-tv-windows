# Busca la última versión de Ol Producciones TV para Windows y la instala sola, sin preguntas.
param([switch]$Manual)
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}
$Repo = 'OLProducciones/ol-producciones-tv-windows'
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

function UltimaVersion {
    $motivo = ''
    try {
        $resp = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers @{ 'User-Agent' = 'OlProduccionesTV' } -TimeoutSec 15
        $asset = $resp.assets | Where-Object { $_.name -like '*.exe' } | Select-Object -First 1
        $url = if ($asset) { $asset.browser_download_url } else { "https://github.com/$Repo/releases/download/$($resp.tag_name)/ol-producciones-tv-instalador.exe" }
        return @{ Tag = $resp.tag_name; Url = $url; Nombre = 'ol-producciones-tv-instalador.exe' }
    } catch { $motivo = $_.Exception.Message }
    try {
        $rq = [Net.HttpWebRequest]::Create("https://github.com/$Repo/releases/latest")
        $rq.AllowAutoRedirect = $false; $rq.UserAgent = 'OlProduccionesTV'; $rq.Timeout = 15000
        $rs = $rq.GetResponse()
        $loc = $rs.Headers['Location']; $rs.Close()
        if (-not $loc -or $loc -notmatch '/tag/(.+)$') { throw 'la página de versiones no indicó la última versión' }
        $tag = $Matches[1]
        return @{ Tag = $tag; Url = "https://github.com/$Repo/releases/download/$tag/ol-producciones-tv-instalador.exe"; Nombre = 'ol-producciones-tv-instalador.exe' }
    } catch { throw "Probé dos caminos: $motivo / $($_.Exception.Message)" }
}

try {
    $u = UltimaVersion
    $tag = $u.Tag
    if (-not (EsMasNueva $tag $Version)) {
        if ($Manual) {
            Add-Type -AssemblyName System.Windows.Forms
            [void][System.Windows.Forms.MessageBox]::Show("Ya tienes la última versión, la $Version.", 'Ol Producciones TV', 'OK', 'Information')
        }
        exit 0
    }
    try { (New-Object -ComObject SAPI.SpVoice).Speak("Ol Producciones TV encontró la versión nueva $($tag -replace '[^0-9.]', '') y la está descargando. Cuando termine, el programa se cerrará un momento y volverá a abrir solo, ya actualizado.", 0) | Out-Null } catch {}
    $destino = Join-Path $env:TEMP $u.Nombre
    Invoke-WebRequest -Uri $u.Url -OutFile $destino -TimeoutSec 300 -UseBasicParsing
    Start-Process -FilePath $destino -WindowStyle Hidden
} catch {
    if ($Manual) {
        Add-Type -AssemblyName System.Windows.Forms
        [void][System.Windows.Forms.MessageBox]::Show("No se pudo buscar o descargar la actualización. $($_.Exception.Message). Si tu internet funciona, puede ser un bloqueo temporal de GitHub; inténtalo de nuevo en unos minutos.", 'Ol Producciones TV', 'OK', 'Error')
    }
}
