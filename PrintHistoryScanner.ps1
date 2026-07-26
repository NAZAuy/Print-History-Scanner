# Run in PowerShell as Administrator

$LogName = "Microsoft-Windows-PrintService/Operational"
$EventID = 307

function PauseAndExit {
    Write-Host "Press any key to close this window..." -ForegroundColor White
    [void]$Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit
}

# Notify the user that administrator privileges are required
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "[-] This script requires administrator privileges. Please run it as an administrator." -ForegroundColor Red
    PauseAndExit
}

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "   LAST PRINT RECORDS (LOCAL AND NETWORK)                 " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "Searching for events in the system...`n" -ForegroundColor Yellow

$log = Get-WinEvent -ListLog $LogName
if (-not $log.IsEnabled) {
    Write-Host "[-] Print operational logging is DISABLED." -ForegroundColor Red
    # Ask the user whether to enable the print operational log
    $activar = Read-Host "Do you want to enable print operational logging? (Y/N)"
    if ($activar -eq "Y" -or $activar -eq "y") {
        try {
            wevtutil.exe sl $LogName /e:true
            Write-Host "[+] Print operational logging enabled successfully." -ForegroundColor Green
        } catch {
            Write-Host "[-] Error enabling print operational logging." -ForegroundColor Red
        }
    } else {
        Write-Host "[-] Print operational logging was not enabled. Exiting script." -ForegroundColor Red
    }
    PauseAndExit
} else {
    Write-Host "[+] Print operational logging is ENABLED." -ForegroundColor Green
}

try {
    $events = Get-WinEvent -FilterHashtable @{LogName=$LogName; Id=$EventID} -MaxEvents 20 -ErrorAction Stop
} catch {
    Write-Host "[-] No recent print records were found (ID 307)." -ForegroundColor Red
    PauseAndExit
}

foreach ($event in $events) {
    # Extract the message text as it appears in Event Viewer
    $Message = $event.Message
    $Fecha   = $event.TimeCreated

    # Initialize default variables
    $Document = "Unknown"; $User = "Unknown"; $Client = "Unknown"
    $Print = "Unknown"; $Size = "Unknown"; $Page = "Unknown"

    # Parse the text using exact Spanish event log patterns
    if ($Message -match "El documento (?<Doc>.*?), (?<User>.*?) propiedad de (?<Owner>.*?) en (?<Client>.*?) se imprimió en (?<Print>.*?) mediante") {
        $Document = $Matches['User'].Trim()    # Actual name of the document/print job
        $User   = $Matches['Owner'].Trim()   # User who submitted the print job
        $Client    = $Matches['Client'].Trim()  # Source PC (Local or Network)
        $Print = $Matches['Print'].Trim()   # Printer model
    }

    # Extract the size in bytes
    if ($Message -match "Tamaño en bytes: (?<Bytes>\d+)") {
        $Bytes = [int64]$Matches['Bytes']
        $Size = [string]([math]::Round($Bytes / 1KB, 2)) + " KB"
    }

    # Extract the printed pages
    if ($Message -match "Páginas imprimidas: (?<Pages>\d+)") {
        $Page = $Matches['Pages']
    }

    # Clean visual format in the console
    Write-Host "----------------------------------------------------------" -ForegroundColor Gray
    Write-Host "Date/Time:   " -NoNewline -ForegroundColor White; Write-Host $Fecha -ForegroundColor Green
    Write-Host "Document:    " -NoNewline -ForegroundColor White; Write-Host $Document -ForegroundColor Yellow
    Write-Host "User:        " -NoNewline -ForegroundColor White; Write-Host $User -ForegroundColor Cyan
    Write-Host "From PC:     " -NoNewline -ForegroundColor White; Write-Host $Client -ForegroundColor Magenta
    Write-Host "Printer:     " -NoNewline -ForegroundColor White; Write-Host $Print -ForegroundColor DarkYellow
    Write-Host "Pages:       " -NoNewline -ForegroundColor White; Write-Host $Page -ForegroundColor Cyan
    Write-Host "Size:        " -NoNewline -ForegroundColor White; Write-Host $Size -ForegroundColor Cyan
}
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "`nProcess completed." -ForegroundColor Yellow

PauseAndExit