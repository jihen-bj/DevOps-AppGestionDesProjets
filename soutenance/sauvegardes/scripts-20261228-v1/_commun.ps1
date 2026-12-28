# Fonctions partagées. Ce fichier ne fait rien tout seul.
$ErrorActionPreference = 'Stop'
$Racine  = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$K8s     = Join-Path $Racine 'k8s'
$Preuves = Join-Path (Split-Path $PSScriptRoot -Parent) 'preuves'
$Ns      = 'gestion-projets'
$script:Code = 0
$script:Echecs = 0
$script:ASecretiser = @()

function Ouvrir-Journal($nom) {
    if (-not (Test-Path $Preuves)) { New-Item -ItemType Directory -Path $Preuves | Out-Null }
    $script:Journal = Join-Path $Preuves ("{0}-{1}.txt" -f $nom, (Get-Date -Format 'yyyyMMdd-HHmmss'))
}
# Écrit à l'écran et dans le journal, en masquant les mots de passe connus.
function Dire($texte, $couleur = 'Gray') {
    foreach ($ligne in @($texte)) {
        $l = "$ligne"
        foreach ($s in $script:ASecretiser) { if ($s) { $l = $l.Replace($s, '********') } }
        Write-Host $l -ForegroundColor $couleur
        Add-Content -Path $script:Journal -Value $l -Encoding UTF8
    }
}
function Titre($t) { Dire ''; Dire "=== $t ===" 'Cyan' }
function Arreter($raison) {
    Dire ''; Dire "ARRET : $raison" 'Red'
    Dire "Rien n'a été supprimé. Journal : $script:Journal" 'Yellow'
    exit 1
}
# Lance kubectl, toujours et uniquement sur le cluster minikube.
function K {
    $ErrorActionPreference = 'Continue'
    $sortie = & kubectl --context minikube @args 2>&1 | ForEach-Object { "$_" }
    $script:Code = $LASTEXITCODE
    $sortie
}
function Montrer { Dire "> kubectl $($args -join ' ')" 'DarkGray'; Dire (K @args) }
function Verifier($nom, $ok, $detail = '') {
    if ($ok) { Dire "[OK]    $nom $detail" 'Green' } else { $script:Echecs++; Dire "[ECHEC] $nom $detail" 'Red' }
}
function Port-Occupe($port) {
    $c = New-Object Net.Sockets.TcpClient
    try { $c.Connect('127.0.0.1', $port); $true } catch { $false } finally { $c.Close() }
}
function Verifier-Cluster {
    if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) { Arreter 'kubectl est introuvable.' }
    $n = K get nodes --no-headers
    if ($script:Code -ne 0) { Arreter "Le cluster minikube ne répond pas : $n" }
    Dire $n
    if ("$n" -notmatch '\sReady\s') { Arreter "Le noeud minikube n'est pas Ready." }
}
# Nom du Pod prêt d'un composant, ou rien.
function Pod-Pret($nom, $sauf = '') {
    foreach ($l in @(K get pods -n $Ns -l "app.kubernetes.io/name=$nom" --no-headers)) {
        $c = "$l" -split '\s+'
        if ($c.Count -ge 3 -and $c[1] -eq '1/1' -and $c[2] -eq 'Running' -and $c[0] -ne $sauf) { return $c[0] }
    }
}
function Attendre-Pod($nom, $sauf = '', $secondes = 300) {
    $fin = (Get-Date).AddSeconds($secondes)
    while ((Get-Date) -lt $fin) { $p = Pod-Pret $nom $sauf; if ($p) { return $p }; Start-Sleep -Seconds 3 }
}
# Ouvre une redirection de port et rend le processus, pour pouvoir le fermer ensuite.
function Ouvrir-Port($service, $local, $distant) {
    $tmp = [IO.Path]::GetTempFileName()
    $p = Start-Process kubectl -ArgumentList "--context minikube port-forward service/$service ${local}:$distant -n $Ns" -NoNewWindow -PassThru -RedirectStandardOutput $tmp -RedirectStandardError "$tmp.err"
    for ($i = 0; $i -lt 30; $i++) {
        if ($p.HasExited) { break }
        if (Port-Occupe $local) { return $p }
        Start-Sleep -Milliseconds 500
    }
    $err = Get-Content "$tmp.err" -ErrorAction SilentlyContinue
    if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }
    Arreter "Impossible d'ouvrir le port $local vers $service. $err"
}
function Fermer-Port($p) { if ($p -and -not $p.HasExited) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue } }
