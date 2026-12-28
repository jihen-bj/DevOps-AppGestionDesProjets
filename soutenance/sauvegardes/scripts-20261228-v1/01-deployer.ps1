# Déploie MySQL, puis le backend, puis le frontend dans Minikube.
# Ne supprime rien. S'arrête à la première erreur. Peut être relancé sans risque.
. "$PSScriptRoot\_commun.ps1"
Ouvrir-Journal '01-deploiement'

Titre 'Phase A : vérifications'
Dire "Date : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Verifier-Cluster
if ($env:OS -eq 'Windows_NT') {
    $ram = [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 2)
    Dire "RAM libre : $ram Go"
    if ($ram -lt 2.5) { Arreter 'Moins de 2,5 Go de RAM libre. Ferme des applications, puis relance.' }
}
if ("$(K get storageclass --no-headers)" -notmatch '\(default\)') { Arreter 'Aucune StorageClass par défaut.' }
Dire 'StorageClass par défaut : présente'
$fichiers = '00-namespace','01-configmap','02-mysql-pvc','03-mysql-deployment','04-mysql-service','05-backend-deployment','06-backend-service','07-frontend-deployment','08-frontend-service'
foreach ($f in $fichiers) { if (-not (Test-Path (Join-Path $K8s "$f.yaml"))) { Arreter "Fichier absent : k8s\$f.yaml" } }
Dire 'Les 9 manifests sont présents (le Secret d''exemple n''est jamais utilisé).'

Dire ''
Dire 'Ce script va créer dans Minikube : le namespace gestion-projets, le Secret mysql-secret,' 'Yellow'
Dire 'un volume MySQL de 1 Gi, 3 Pods et 3 Services. Il ne supprime rien.' 'Yellow'
if ((Read-Host 'Continuer ? (O/N)') -notmatch '^[oO]') { Dire 'Annulé, rien n''a été créé.'; exit 0 }

function Appliquer($nom) {
    Dire "> kubectl apply -f k8s/$nom.yaml" 'DarkGray'
    Dire (K apply -f (Join-Path $K8s "$nom.yaml"))
    if ($script:Code -ne 0) { Arreter "Échec de $nom.yaml" }
}
function Attendre-Deploiement($nom, $delai) {
    Dire "Attente de $nom (maximum $delai, le premier téléchargement peut être long)..."
    Dire (K rollout status "deployment/$nom" -n $Ns "--timeout=$delai")
    if ($script:Code -ne 0) {
        Titre "Diagnostic $nom"
        Montrer get pods -n $Ns -o wide
        Montrer describe pods -n $Ns -l "app.kubernetes.io/name=$nom"
        Montrer logs "deployment/$nom" -n $Ns --all-containers --tail=80
        Arreter "$nom n'a pas démarré. La cause est dans le diagnostic ci-dessus."
    }
    Verifier "$nom est prêt" $true
}

Titre 'Phase B : namespace et Secret'
Appliquer '00-namespace'
$null = K get secret mysql-secret -n $Ns
if ($script:Code -eq 0) {
    Dire 'Le Secret mysql-secret existe déjà : conservé sans modification.'
} else {
    $null = K get pvc mysql-pvc -n $Ns
    if ($script:Code -eq 0) { Arreter 'Le volume MySQL existe mais pas le Secret. Un nouveau mot de passe ne correspondrait pas à la base.' }
    $source = $global:rootPw
    if (-not $source) { $source = Read-Host 'Mot de passe root MySQL (saisie masquée)' -AsSecureString }
    else { Dire 'Mot de passe root repris depuis la variable $rootPw de cette fenêtre.' }
    if ($source -is [securestring]) { $root = (New-Object Net.NetworkCredential('', $source)).Password } else { $root = "$source" }
    if ([string]::IsNullOrEmpty($root)) { Arreter 'Mot de passe root vide.' }
    $script:ASecretiser += $root
    if ($root -cnotmatch '^[A-Za-z0-9_.!@#%+=:,?*$&()-]+$') { Arreter 'Le mot de passe root contient un caractère risqué pour MySQL (espace, accent, apostrophe, guillemet ou \).' }
    # Compte de l'application : mot de passe aléatoire, jamais affiché, conservé dans le Secret.
    $octets = New-Object byte[] 24
    $alea = [Security.Cryptography.RandomNumberGenerator]::Create(); $alea.GetBytes($octets); $alea.Dispose()
    $app = -join ($octets | ForEach-Object { '{0:x2}' -f $_ })
    $script:ASecretiser += $app
    $b64 = { param($s) [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($s)) }
    $OutputEncoding = [Text.Encoding]::ASCII
    $json = @{ apiVersion = 'v1'; kind = 'Secret'; type = 'Opaque'
        metadata = @{ name = 'mysql-secret'; namespace = $Ns }
        data = @{ 'mysql-root-password' = (& $b64 $root); 'mysql-user' = (& $b64 'gestion_user'); 'mysql-password' = (& $b64 $app) }
    } | ConvertTo-Json -Depth 5
    # Les valeurs passent par l'entrée standard : ni fichier, ni ligne de commande.
    $ErrorActionPreference = 'Continue'
    $r = $json | & kubectl --context minikube create -f - 2>&1 | ForEach-Object { "$_" }
    $c = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    Remove-Variable json, app
    if ($c -ne 0) { Arreter "Création du Secret impossible : $r" }
    Dire $r
}
Montrer get secret mysql-secret -n $Ns

Titre 'Simulation côté serveur (dry-run)'
Dire (K apply --dry-run=server -f $K8s)
if ($script:Code -ne 0) { Arreter 'La simulation a échoué, rien d''autre n''a été déployé.' }

Titre 'Phase C1 : MySQL'
'01-configmap','02-mysql-pvc','03-mysql-deployment','04-mysql-service' | ForEach-Object { Appliquer $_ }
Attendre-Deploiement 'mysql' '10m'
Montrer get pvc -n $Ns

Titre 'Phase C2 : backend'
'05-backend-deployment','06-backend-service' | ForEach-Object { Appliquer $_ }
Attendre-Deploiement 'backend' '10m'
Montrer logs deployment/backend -n $Ns -c backend --tail=25

Titre 'Phase C3 : frontend'
'07-frontend-deployment','08-frontend-service' | ForEach-Object { Appliquer $_ }
Attendre-Deploiement 'frontend' '5m'

Titre 'État final'
Montrer get 'pods,services,pvc' -n $Ns -o wide
Montrer get endpointslices -n $Ns
Montrer get pods -n $Ns -o 'custom-columns=POD:.metadata.name,IMAGE:.status.containerStatuses[0].imageID'
Montrer get events -n $Ns --sort-by=.lastTimestamp
Dire ''
Dire "DEPLOIEMENT TERMINE. Journal : $script:Journal" 'Green'
Dire 'Étape suivante : .\soutenance\scripts\02-tester.ps1' 'Green'
