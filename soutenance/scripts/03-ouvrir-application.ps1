# Ouvre l'accès à l'application pour la démonstration. Relance les redirections si un Pod est remplacé.
. "$PSScriptRoot\_commun.ps1"
Ouvrir-Journal '03-acces'
Verifier-Cluster
foreach ($port in 8080, 4200) { if (Port-Occupe $port) { Arreter "Le port $port est déjà utilisé." } }
$pfB = $null; $pfF = $null
try {
    $pfB = Ouvrir-Port 'backend' 8080 8080
    $pfF = Ouvrir-Port 'frontend' 4200 80
    Dire 'Application : http://localhost:4200' 'Green'
    Dire 'API         : http://localhost:8080/entreprise/all' 'Green'
    Dire 'Garde cette fenêtre ouverte. Ctrl+C pour fermer les accès (l''application continue dans Minikube).' 'Yellow'
    while ($true) {
        Start-Sleep -Seconds 2
        if ($pfB.HasExited -and (Pod-Pret 'backend')) { Dire 'Backend remplacé : accès rouvert.'; $pfB = Ouvrir-Port 'backend' 8080 8080 }
        if ($pfF.HasExited -and (Pod-Pret 'frontend')) { Dire 'Frontend remplacé : accès rouvert.'; $pfF = Ouvrir-Port 'frontend' 4200 80 }
    }
} finally { Fermer-Port $pfB; Fermer-Port $pfF }
