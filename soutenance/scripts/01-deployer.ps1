# Déploie l'application dans Minikube, une étape à la fois.
#   .\01-deployer.ps1            contrôle seulement, ne crée rien
#   .\01-deployer.ps1 secret     namespace et Secret, puis simulation
#   .\01-deployer.ps1 mysql      volume et base MySQL
#   .\01-deployer.ps1 backend    API Spring Boot
#   .\01-deployer.ps1 frontend   site Angular
# Ne supprime rien. S'arrête à la première erreur. Chaque étape peut être relancée.
param([ValidateSet('controle', 'secret', 'mysql', 'backend', 'frontend')][string]$Etape = 'controle')
. "$PSScriptRoot\_commun.ps1"
Ouvrir-Journal "01-$Etape"

Titre "Contrôles (étape demandée : $Etape)"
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

foreach ($port in 8080, 4200) {
    if (Port-Occupe $port) { Dire "Port $port : OCCUPÉ. Le déploiement reste possible, mais il faudra le libérer avant les tests." 'Yellow' }
    else { Dire "Port $port : libre" }
}

function Suite($texte) { Dire ''; Dire $texte 'Green'; Dire "Journal : $script:Journal"; exit 0 }
function Confirmer($texte) {
    Dire ''; Dire $texte 'Yellow'
    if ((Read-Host 'Continuer ? (O/N)') -notmatch '^[oO]') { Dire 'Annulé, rien n''a été créé.'; exit 0 }
}
function Exiger-Pret($nom) { if (-not (Pod-Pret $nom)) { Arreter "$nom n'est pas prêt. Termine d'abord l'étape $nom." } }

function Appliquer($nom) {
    Dire "> kubectl apply -f k8s/$nom.yaml" 'DarkGray'
    Dire (K apply -f (Join-Path $K8s "$nom.yaml"))
    if ($script:Code -ne 0) { Arreter "Échec de $nom.yaml" }
}
function Attendre-Deploiement($nom, $minutes) {
    Dire "Attente de $nom (maximum $minutes minutes, le premier téléchargement peut être long)..."
    $fin = (Get-Date).AddMinutes($minutes); $motif = ''; $dernier = ''
    while ($true) {
        $r = K rollout status "deployment/$nom" -n $Ns --timeout=10s
        if ($script:Code -eq 0) { Dire $r; Verifier "$nom est prêt" $true; return }
        $etat = "$(K get pods -n $Ns -l "app.kubernetes.io/name=$nom" --no-headers)"
        if ($etat -ne $dernier) { Dire "  $(Get-Date -Format 'HH:mm:ss')  $etat"; $dernier = $etat }
        # Erreurs qui ne se résolvent pas en attendant.
        if ($etat -match 'ImagePullBackOff|InvalidImageName|CreateContainerConfigError|CrashLoopBackOff') { $motif = $Matches[0]; break }
        if ((Get-Date) -gt $fin) { $motif = 'délai dépassé'; break }
    }
    Titre "Diagnostic $nom"
    Montrer get pods -n $Ns -o wide
    Montrer describe pods -n $Ns -l "app.kubernetes.io/name=$nom"
    Montrer logs "deployment/$nom" -n $Ns --all-containers --tail=80
    Arreter "$nom n'a pas démarré ($motif). La cause est dans le diagnostic ci-dessus."
}

if ($Etape -eq 'controle') {
    Titre 'Ressources déjà présentes'
    Montrer get namespaces
    Montrer get 'pods,services,pvc' -n $Ns
    Suite 'CONTROLE REUSSI. Rien n''a été créé.'
}

if ($Etape -eq 'secret') {
Confirmer 'Cette étape crée le namespace gestion-projets et le Secret mysql-secret. Aucun Pod n''est lancé.'
Titre 'Namespace et Secret'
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
    $script:ASecretiser += [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($app))
    $script:ASecretiser += [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($root))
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

Suite 'ETAPE SECRET REUSSIE. Étape suivante : mysql'
}

$null = K get secret mysql-secret -n $Ns
if ($script:Code -ne 0) { Arreter 'Le Secret mysql-secret est absent. Lance d''abord l''étape secret.' }
Charger-Masque

if ($Etape -eq 'mysql') {
    Confirmer 'Cette étape crée la configuration, le volume de 1 Gi et le Pod MySQL (télécharge l''image mysql:8.0).'
    Titre 'MySQL'
    '01-configmap', '02-mysql-pvc', '03-mysql-deployment', '04-mysql-service' | ForEach-Object { Appliquer $_ }
    Attendre-Deploiement 'mysql' 10
    Montrer get 'pods,services,pvc' -n $Ns
    Verifier 'Volume attaché (Bound)' ("$(K get pvc mysql-pvc -n $Ns -o 'jsonpath={.status.phase}')" -eq 'Bound')
    $bases = K exec deployment/mysql -n $Ns '--' sh -c 'echo SHOW DATABASES | MYSQL_PWD=$MYSQL_PASSWORD mysql -u$MYSQL_USER'
    Dire $bases
    Verifier 'gestion_user accède à test_db' ("$bases" -match 'test_db')
    if ($script:Echecs) { Arreter 'MySQL est démarré, mais une vérification a échoué.' }
    Suite 'ETAPE MYSQL REUSSIE. Étape suivante : backend'
}

if ($Etape -eq 'backend') {
    Exiger-Pret 'mysql'
    Confirmer 'Cette étape crée le Pod et le Service backend. Spring Boot créera ses tables dans test_db.'
    Titre 'Backend'
    '05-backend-deployment', '06-backend-service' | ForEach-Object { Appliquer $_ }
    Attendre-Deploiement 'backend' 10
    Montrer logs deployment/backend -n $Ns -c backend --tail=25
    $rep = K get --raw "/api/v1/namespaces/$Ns/services/backend:8080/proxy/entreprise/all"
    Verifier 'L''API répond et lit MySQL' ($script:Code -eq 0 -and "$rep" -match '^\[') "réponse : $("$rep".Substring(0, [math]::Min(80, "$rep".Length)))"
    if ($script:Echecs) { Arreter 'Le backend est démarré, mais une vérification a échoué.' }
    Suite 'ETAPE BACKEND REUSSIE. Étape suivante : frontend'
}

Exiger-Pret 'mysql'; Exiger-Pret 'backend'
Confirmer 'Cette étape crée le Pod et le Service frontend.'
Titre 'Frontend'
'07-frontend-deployment', '08-frontend-service' | ForEach-Object { Appliquer $_ }
Attendre-Deploiement 'frontend' 5
$rep = K get --raw "/api/v1/namespaces/$Ns/services/frontend:80/proxy/"
Verifier 'La page Angular est servie' ("$rep" -match '<app-root')
Titre 'État final'
Montrer get 'pods,services,pvc' -n $Ns -o wide
Montrer get endpointslices -n $Ns
Montrer get pods -n $Ns -o 'custom-columns=POD:.metadata.name,IMAGE:.status.containerStatuses[0].imageID'
Montrer get events -n $Ns --sort-by=.lastTimestamp
if ($script:Echecs) { Arreter 'Une vérification a échoué.' }
Suite 'DEPLOIEMENT TERMINE. Étape suivante : .\soutenance\scripts\02-tester.ps1'
