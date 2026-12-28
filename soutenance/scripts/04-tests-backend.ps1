# Exécute les tests Maven et JaCoCo sur une COPIE temporaire du backend. Le projet n'est pas modifié.
. "$PSScriptRoot\_commun.ps1"
Ouvrir-Journal '04-tests-backend'
$copie = Join-Path ([IO.Path]::GetTempPath()) ("backend-tests-" + (Get-Date -Format 'yyyyMMddHHmmss'))
New-Item -ItemType Directory -Path $copie | Out-Null
foreach ($x in 'pom.xml','src','.mvn','mvnw','mvnw.cmd') { Copy-Item (Join-Path $Racine "backend/$x") $copie -Recurse }
Titre 'Tests backend'
Dire "Copie de travail : $copie"
$mvn = if (Get-Command mvn -ErrorAction SilentlyContinue) { 'mvn' } else { Join-Path $copie 'mvnw.cmd' }
$complet = Join-Path $Preuves '04-maven-complet.txt'
Push-Location $copie
try {
    $ErrorActionPreference = 'Continue'
    Dire (& java -version 2>&1 | ForEach-Object { "$_" } | Select-Object -First 1)
    & $mvn -B clean test 2>&1 | ForEach-Object { "$_" } | Tee-Object -FilePath $complet | Where-Object { $_ -match 'Tests run|ERROR|BUILD|FAIL|Java version' } | ForEach-Object { Dire $_ }
    $codeMvn = $LASTEXITCODE
} finally { Pop-Location; $ErrorActionPreference = 'Stop' }
Verifier 'mvn clean test' ($codeMvn -eq 0) "code $codeMvn"
$csv = Join-Path $copie 'target/site/jacoco/jacoco.csv'
if (Test-Path $csv) {
    $l = Import-Csv $csv
    foreach ($m in 'LINE','INSTRUCTION','BRANCH') {
        $ok = ($l | Measure-Object "${m}_COVERED" -Sum).Sum; $ko = ($l | Measure-Object "${m}_MISSED" -Sum).Sum
        if ($ok + $ko) { Dire ("Couverture {0} : {1:N1} % ({2}/{3})" -f $m, (100 * $ok / ($ok + $ko)), $ok, ($ok + $ko)) }
    }
    Copy-Item $csv (Join-Path $Preuves '04-jacoco.csv') -Force
} else { Verifier 'Rapport JaCoCo généré' $false }
Dire "Journal : $script:Journal"
exit $script:Echecs
