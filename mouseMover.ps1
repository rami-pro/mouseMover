<#
.SYNOPSIS
    Mouse Jiggler : simule une activité souris pour empêcher la mise en veille.
.DESCRIPTION
    Déplace la souris de 1 px puis la remet, à intervalle régulier.
    Paramétrable : intervalle, durée totale, arrêt sur inactivité, heure de fin.
    Arrêt propre avec Ctrl+C (reste durable : la souris revient à sa position).
.PARAMETER IntervalSeconds
    Intervalle entre deux "jiggles" (défaut : 60 s, soit moins que le timeout Windows de 60 s).
.PARAMETER DurationMinutes
    Durée de simulation en minutes. 0 (défaut) = illimité, jusqu'à Ctrl+C.
.PARAMETER StopAt
    Heure de fin alternative, ex. "18:30". Ignorée si DurationMinutes > 0.
.PARAMETER Quiet
    Réduit l'affichage console (un point par jiggle au lieu d'une ligne).
.EXAMPLE
    .\MouseJiggler.ps1
.EXAMPLE
    .\MouseJiggler.ps1 -DurationMinutes 30
.EXAMPLE
    .\MouseJiggler.ps1 -IntervalSeconds 45 -StopAt "18:30" -Quiet
#>

param(
    [ValidateRange(1, 3600)]
    [int]$IntervalSeconds = 40,

    [ValidateRange(0, 14400)]
    [int]$DurationMinutes = 0,

    [string]$StopAt = "",

    [switch]$Quiet
)

# ---------- Code natif : déplacement de la souris ----------
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class MouseJiggler
{
    [DllImport("user32.dll")]
    public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, int dwExtraInfo);

    public const uint MOUSEEVENTF_MOVE = 0x0001;

    // Petit déplacement aller-retour de 1 pixel
    public static void Jiggle()
    {
        mouse_event(MOUSEEVENTF_MOVE, 1, 1, 0, 0);
        System.Threading.Thread.Sleep(50);
        mouse_event(MOUSEEVENTF_MOVE, unchecked((uint)-1), unchecked((uint)-1), 0, 0);
    }
}
"@

# ---------- Détermination de l'heure de fin ----------
$endTime = $null
if ($DurationMinutes -gt 0) {
    $endTime = (Get-Date).AddMinutes($DurationMinutes)
}
elseif ($StopAt -ne "") {
    try {
        $endTime = Get-Date $StopAt
        if ($endTime -le (Get-Date)) { $endTime = $endTime.AddDays(1) }   # "18:30" déjà passé -> demain
    }
    catch {
        Write-Host "Heure '$StopAt' invalide (format attendu : HH:mm ou HH:mm:ss)." -ForegroundColor Red
        exit 1
    }
}

# ---------- Bannière ----------
$Host.UI.RawUI.WindowTitle = "Mouse Jiggler"
Write-Host ""
Write-Host "  ===  Mouse Jiggler  ===" -ForegroundColor Cyan
Write-Host ("  Intervalle : {0} s" -f $IntervalSeconds)
if ($endTime) {
    Write-Host ("  Fin        : {0:HH:mm:ss}" -f $endTime)
} else {
    Write-Host "  Fin        : illimitee (Ctrl+C pour arreter)"
}
Write-Host "  Ctrl+C     : arret propre" -ForegroundColor DarkGray
Write-Host ""

# ---------- Boucle principale, arrêt propre ----------
$count = 0
try {
    while ($true) {
        [MouseJiggler]::Jiggle()
        $count++

        if ($endTime) {
            $remaining = ($endTime - (Get-Date)).TotalSeconds
            if ($remaining -le 0) {
                Write-Host ""
                Write-Host ("Durée atteinte. {0} jiggles effectues." -f $count) -ForegroundColor Green
                break
            }
            if (-not $Quiet) {
                Write-Host ("[{0:HH:mm:ss}] Jiggle #{1}  -  {2:N0} min restantes" -f (Get-Date), $count, ($remaining / 60))
            } else {
                Write-Host "." -NoNewline -ForegroundColor DarkGray
            }
        }
        else {
            if (-not $Quiet) {
                Write-Host ("[{0:HH:mm:ss}] Jiggle #{1}" -f (Get-Date), $count)
            } else {
                Write-Host "." -NoNewline -ForegroundColor DarkGray
            }
        }

        Start-Sleep -Seconds $IntervalSeconds
    }
}
finally {
    Write-Host ""
    Write-Host ("Arret. {0} jiggles effectues." -f $count) -ForegroundColor Yellow
}