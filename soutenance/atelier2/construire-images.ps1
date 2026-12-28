# Atelier 2, partie 1 : construit spring-backend:1.0 et angular-frontend:1.0 et les charge dans Minikube.
# Le projet original est seulement lu : les adresses sont adaptées dans une copie temporaire.
. "$PSScriptRoot\..\scripts\_commun.ps1"
Ouvrir-Journal 'atelier2-images'
$images = 'spring-backend:1.0', 'angular-frontend:1.0'

function Executer($titre, $programme, [string[]]$arguments) {
    Dire "> $programme $($arguments -join ' ')" 'DarkGray'
    $ErrorActionPreference = 'Continue'
    & $programme @arguments
    $c = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($c -ne 0) { Arreter "$titre a échoué (code $c)." }
    Dire "[OK]    $titre" 'Green'
}
# Remplace un texte dans un fichier de la COPIE et vérifie qu'il y était exactement une fois.
function Adapter($fichier, $ancien, $nouveau) {
    $t = [IO.File]::ReadAllText($fichier)
    if (($t.Length - $t.Replace($ancien, '').Length) / $ancien.Length -ne 1) { Arreter "Texte attendu introuvable ou multiple dans $fichier" }
    [IO.File]::WriteAllText($fichier, $t.Replace($ancien, $nouveau), (New-Object Text.UTF8Encoding($false)))
    Dire "  adapté : $(Split-Path $fichier -Leaf)"
}

Titre 'Contrôles'
Verifier-Cluster
foreach ($p in 'docker', 'minikube') { if (-not (Get-Command $p -ErrorAction SilentlyContinue)) { Arreter "$p est introuvable." } }
$ErrorActionPreference = 'Continue'
$deja = @($images | Where-Object { $null = & docker image inspect $_ 2>&1; $LASTEXITCODE -eq 0 })
$ErrorActionPreference = 'Stop'
if ($deja.Count) {
    Dire "Image déjà présente dans Docker : $($deja -join ', ')" 'Yellow'
    if ((Read-Host 'La reconstruire ? (O/N)') -notmatch '^[oO]') { Dire 'Annulé, rien n''a changé.'; exit 0 }
}

Titre 'Copie temporaire adaptée'
$copie = Join-Path ([IO.Path]::GetTempPath()) ("atelier2-" + (Get-Date -Format 'yyyyMMddHHmmss'))
$back = Join-Path $copie 'backend'; $front = Join-Path $copie 'frontend'
New-Item -ItemType Directory -Path $back, $front | Out-Null
foreach ($x in 'pom.xml', 'src', '.dockerignore') { Copy-Item (Join-Path $Racine "backend/$x") $back -Recurse }
foreach ($x in 'package.json', 'package-lock.json', 'angular.json', 'tsconfig.json', 'tsconfig.app.json', 'tsconfig.spec.json', 'public', 'src', '.dockerignore') { Copy-Item (Join-Path $Racine "frontend/$x") $front -Recurse }
Copy-Item (Join-Path $PSScriptRoot 'dockerfiles/backend/Dockerfile') $back
Copy-Item (Join-Path $PSScriptRoot 'dockerfiles/frontend/Dockerfile') $front
Dire "Copie : $copie"
foreach ($c in 'Entreprise', 'Equipe', 'Projet', 'ProjetDetaille') {
    Adapter (Join-Path $back "src/main/java/tn/esprit/backend/controller/${c}Controller.java") 'http://localhost:4200' 'http://localhost:30080'
}
foreach ($s in 'entreprise', 'equipe', 'projet', 'projet-detaille') {
    Adapter (Join-Path $front "src/app/services/$s.service.ts") 'http://localhost:8080/' 'http://localhost:30081/api/'
}
$prop = Join-Path $back 'src/main/resources/application.properties'
[IO.File]::AppendAllText($prop, "`r`nserver.servlet.context-path=/api`r`n")
Dire '  adapté : application.properties (préfixe /api)'

Titre 'Construction (plusieurs minutes la première fois)'
Executer 'Construction du backend' 'docker' @('build', '-t', $images[0], $back)
Executer 'Construction du frontend' 'docker' @('build', '-t', $images[1], $front)

Titre 'Chargement dans Minikube'
foreach ($i in $images) { Executer "Chargement de $i" 'minikube' @('image', 'load', $i) }
$ErrorActionPreference = 'Continue'
$liste = @(& minikube image ls 2>&1 | ForEach-Object { "$_" })
$ErrorActionPreference = 'Stop'
foreach ($i in $images) { Verifier "$i visible dans Minikube" ([bool]($liste -match [regex]::Escape($i))) }
if ($script:Echecs) { Arreter 'Une image manque dans Minikube.' }
Dire ''; Dire 'IMAGES PRETES. Passe à la partie 2 du guide.' 'Green'
Dire "Journal : $script:Journal"
