# Ejecutar en PowerShell como Administrador

$LogName = "Microsoft-Windows-PrintService/Operational"
$EventID = 307

# Aviso al usuario que requiere privilegios de administrador
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "[-] Este script requiere privilegios de administrador. Por favor, ejecútelo como administrador." -ForegroundColor Red
    Exit
}

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "   ÚLTIMOS REGISTROS DE IMPRESIÓN (LOCAL Y RED)           " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "Buscando eventos en el sistema...`n" -ForegroundColor Yellow

$log = Get-WinEvent -ListLog $LogName
if (-not $log.IsEnabled) {
    Write-Host "[-] El registro operativo de impresión está DESACTIVADO." -ForegroundColor Red
    # Solicitamos al usuario si decea activar el registro
    $activar = Read-Host "¿Desea activar el registro operativo de impresión? (S/N)"
    if ($activar -eq "S" -or $activar -eq "s") {
        try {
            wevtutil.exe sl $LogName /e:true
            Write-Host "[+] Registro operativo de impresión activado correctamente." -ForegroundColor Green
        } catch {
            Write-Host "[-] Error al activar el registro operativo de impresión." -ForegroundColor Red
        }
    } else {
        Write-Host "[-] No se activó el registro operativo de impresión. Saliendo del script." -ForegroundColor Red
    }
    Exit
} else {
    Write-Host "[+] El registro operativo de impresión está ACTIVADO." -ForegroundColor Green
}

try {
    $events = Get-WinEvent -FilterHashtable @{LogName=$LogName; Id=$EventID} -MaxEvents 20 -ErrorAction Stop
} catch {
    Write-Host "[-] No se encontraron registros de impresión recientes (ID 307)." -ForegroundColor Red
    Exit
}

foreach ($event in $events) {
    # Extraer el mensaje de texto tal cual aparece en el Visor de Eventos
    $Message = $event.Message
    $Fecha   = $event.TimeCreated

    # Inicializar variables por defecto
    $Documento = "Desconocido"; $Usuario = "Desconocido"; $Equipo = "Desconocido"
    $Impresora = "Desconocido"; $Tamaño = "Desconocido"; $Paginas = "Desconocido"

    # Analizar el texto usando patrones exactos en español
    if ($Message -match "El documento (?<Doc>.*?), (?<User>.*?) propiedad de (?<Owner>.*?) en (?<Client>.*?) se imprimió en (?<Print>.*?) mediante") {
        $Documento = $Matches['User'].Trim()    # Nombre real del archivo/trabajo
        $Usuario   = $Matches['Owner'].Trim()   # Usuario que mandó a imprimir
        $Equipo    = $Matches['Client'].Trim()  # PC de origen (Local o Red)
        $Impresora = $Matches['Print'].Trim()   # Modelo de impresora
    }

    # Extraer el tamaño en bytes
    if ($Message -match "Tamaño en bytes: (?<Bytes>\d+)") {
        $Bytes = [int64]$Matches['Bytes']
        $Tamaño = [string]([math]::Round($Bytes / 1KB, 2)) + " KB"
    }

    # Extraer las páginas impresas
    if ($Message -match "Páginas imprimidas: (?<Pages>\d+)") {
        $Paginas = $Matches['Pages']
    }

    # Formato visual limpio en la consola
    Write-Host "----------------------------------------------------------" -ForegroundColor Gray
    Write-Host "Fecha/Hora:  " -NoNewline -ForegroundColor White; Write-Host $Fecha -ForegroundColor Green
    Write-Host "Documento:   " -NoNewline -ForegroundColor White; Write-Host $Documento -ForegroundColor Yellow
    Write-Host "Usuario:     " -NoNewline -ForegroundColor White; Write-Host $Usuario -ForegroundColor Cyan
    Write-Host "Desde PC:    " -NoNewline -ForegroundColor White; Write-Host $Equipo -ForegroundColor Magenta
    Write-Host "Impresora:   " -NoNewline -ForegroundColor White; Write-Host $Impresora -ForegroundColor DarkYellow
    Write-Host "Páginas:     " -NoNewline -ForegroundColor White; Write-Host $Paginas -ForegroundColor Cyan
    Write-Host "Tamaño:      " -NoNewline -ForegroundColor White; Write-Host $Tamaño -ForegroundColor Cyan
}
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "`nProceso finalizado." -ForegroundColor Yellow

# Pausa interactiva para evitar el cierre de la ventana
Write-Host "Presione cualquier tecla para cerrar esta ventana..." -ForegroundColor White
[void]$Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")