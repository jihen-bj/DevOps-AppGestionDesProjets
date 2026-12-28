# Teste l'application réelle.
#   .\02-tester.ps1                accès, CRUD et MySQL. Aucun Pod n'est touché.
#   .\02-tester.ps1 -Resilience    persistance et résilience : remplace les Pods MySQL et backend.
# Ne touche jamais au PVC ni au namespace, et n'efface que les lignes créées par ce test.
param([switch]$Resilience)
. "$PSScriptRoot\_commun.ps1"
Ouvrir-Journal $(if ($Resilience) { '02-resilience' } else { '02-tests' })
$Api = 'http://localhost:8080'
$Site = 'http://localhost:4200'
$pfB = $null; $pfF = $null; $ids = @{}

function Appel($methode, $chemin, $corps = $null) {
    $p = @{ Method = $methode; Uri = "$Api$chemin"; TimeoutSec = 30; Headers = @{ Origin = $Site } }
    if ($null -ne $corps) { $p.Body = ($corps | ConvertTo-Json -Depth 5); $p.ContentType = 'application/json' }
    try { Invoke-RestMethod @p } catch { throw "$methode $chemin : $($_.Exception.Message)" }
}
function Liste($chemin) { $r = Appel GET $chemin; foreach ($x in $r) { $x } }

Titre 'Préparation'
Dire "Date : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Verifier-Cluster
Charger-Masque
foreach ($n in 'mysql','backend','frontend') {
    $p = Pod-Pret $n
    if (-not $p) { Arreter "Le Pod $n n'est pas prêt. Lance d'abord 01-deployer.ps1." }
    Dire "$n : $p"
}
foreach ($port in 8080, 4200) { if (Port-Occupe $port) { Arreter "Le port $port est déjà utilisé. Ferme l'autre programme ou l'autre port-forward." } }
if ($Resilience) { Dire 'Ce test remplace le Pod MySQL puis le Pod backend (courte coupure). Le volume de données n''est pas touché.' 'Yellow' }
else { Dire 'Ce test ajoute 4 lignes de test, puis efface ces 4 lignes. Les autres données ne sont pas touchées.' 'Yellow' }
if ((Read-Host 'Continuer ? (O/N)') -notmatch '^[oO]') { Dire 'Annulé.'; exit 0 }

try {
    $pfB = Ouvrir-Port 'backend' 8080 8080
    $pfF = Ouvrir-Port 'frontend' 4200 80
    $id = Get-Date -Format 'HHmmss'

    if (-not $Resilience) {
    Titre '1. Accès'
    $page = Invoke-WebRequest -Uri "$Site/" -UseBasicParsing -TimeoutSec 20
    Verifier 'Frontend accessible' ($page.StatusCode -eq 200 -and $page.Content -match '<app-root') "code $($page.StatusCode)"
    $route = Invoke-WebRequest -Uri "$Site/equipes" -UseBasicParsing -TimeoutSec 20
    Verifier 'Route Angular /equipes servie par Nginx' ($route.StatusCode -eq 200)
    $js = [regex]::Match($page.Content, 'src="(main[^"]*\.js)"').Groups[1].Value
    $contenu = (Invoke-WebRequest -Uri "$Site/$js" -UseBasicParsing -TimeoutSec 20).Content
    if ($contenu -is [byte[]]) { $contenu = [Text.Encoding]::UTF8.GetString($contenu) }
    Verifier 'Le frontend déployé appelle localhost:8080' ("$contenu" -match 'http://localhost:8080/entreprise') $js
    $rep = Invoke-WebRequest -Uri "$Api/entreprise/all" -UseBasicParsing -TimeoutSec 20 -Headers @{ Origin = $Site }
    Verifier 'Backend accessible' ($rep.StatusCode -eq 200) "code $($rep.StatusCode)"
    $cors = "$($rep.Headers['Access-Control-Allow-Origin'])"
    Verifier 'CORS autorise le frontend' ($cors -eq $Site -or $cors -eq '*') "valeur : $cors"

    Titre '2. CRUD (données de test)'
    $chemins = [ordered]@{
        'entreprise'      = @{ nom = "Test $id"; adresse = 'Tunis' }
        'projet'          = @{ sujet = "Test $id" }
        'equipe'          = @{ nom = "Test $id"; specialite = 'DevOps' }
        'projet-detaille' = @{ description = "Test $id"; technologie = 'Kubernetes'; coutProvisoire = 100; dateDebut = '2026-12-28' }
    }
    $modif = @{ 'entreprise' = 'adresse'; 'projet' = 'sujet'; 'equipe' = 'specialite'; 'projet-detaille' = 'technologie' }
    foreach ($r in $chemins.Keys) {
        $o = Appel POST "/$r/add" $chemins[$r]
        if (-not $o.id) { throw "$r : aucun identifiant renvoyé" }
        $ids[$r] = $o.id
        Verifier "$r : création" ($o.id -gt 0) "id $($o.id)"
        $lu = Appel GET "/$r/get/$($o.id)"
        Verifier "$r : lecture" ($lu.id -eq $o.id)
        $maj = $chemins[$r].Clone(); $maj.id = $o.id; $maj[$modif[$r]] = 'Modifie'
        $null = Appel PUT "/$r/update" $maj
        $lu = Appel GET "/$r/get/$($o.id)"
        Verifier "$r : modification" ($lu.($modif[$r]) -eq 'Modifie')
    }

    Titre '3. Associations par les routes de l''API'
    $e = Appel PUT "/equipe/assign-entreprise/$($ids['equipe'])/$($ids['entreprise'])"
    Verifier 'Équipe affectée à une entreprise' ($e.entreprise.id -eq $ids['entreprise'])
    $null = Appel PUT "/equipe/assign-projet/$($ids['equipe'])/$($ids['projet'])"
    Verifier 'Équipe affectée à un projet (appel accepté)' $true
    $null = Appel PUT "/projet-detaille/assign-projet/$($ids['projet-detaille'])/$($ids['projet'])"
    $liens = @(Liste "/projet-detaille/by-projet/$($ids['projet'])")
    Verifier 'Projet détaillé affecté à un projet' (@($liens | Where-Object { $_.id -eq $ids['projet-detaille'] }).Count -eq 1)

    Titre '4. Défaut connu : association envoyée comme le fait le formulaire Angular'
    $null = Appel PUT '/equipe/update' @{ id = $ids['equipe']; nom = "Test $id"; specialite = 'DevOps'; entreprise = @{ id = $ids['entreprise'] } }
    $apres = Appel GET "/equipe/get/$($ids['equipe'])"
    if ($apres.entreprise) { Dire '[INFO]  Entreprise conservée : le défaut n''est pas reproduit.' 'Green' }
    else { Dire '[DEFAUT CONFIRME] L''entreprise de l''équipe est effacée par une modification depuis le formulaire.' 'Yellow' }

    Titre '5. Lecture directe dans MySQL'
    $lignes = K exec deployment/mysql -n $Ns '--' sh -c 'echo TABLE entreprises | MYSQL_PWD=$MYSQL_PASSWORD mysql -u$MYSQL_USER $MYSQL_DATABASE'
    Dire $lignes
    Verifier 'La ligne créée par l''API est dans MySQL' ("$lignes" -match "Test $id")

    Titre '6. Suppression des données de test'
    foreach ($r in 'equipe','projet-detaille','projet','entreprise') {
        $null = Appel DELETE "/$r/delete/$($ids[$r])"
        $reste = @(Liste "/$r/all" | Where-Object { $_.id -eq $ids[$r] })
        Verifier "$r : suppression" ($reste.Count -eq 0)
        if ($reste.Count -eq 0) { $ids.Remove($r) }
    }
    } else {

    Titre 'A. Persistance MySQL'
    $temoin = Appel POST '/entreprise/add' @{ nom = "Persistance $id"; adresse = 'Minikube' }
    $pvc = "$(K get pvc mysql-pvc -n $Ns -o 'jsonpath={.metadata.uid}')"
    $avant = Pod-Pret 'mysql'
    Dire "Pod MySQL avant : $avant"
    Dire (K delete pod $avant -n $Ns)
    $apres = Attendre-Pod 'mysql' $avant
    Verifier 'Nouveau Pod MySQL prêt' ([bool]$apres) $apres
    if (-not $apres) { throw 'MySQL n''est pas redevenu prêt.' }
    Verifier 'Même volume (PVC) conservé' ($pvc -and $pvc -eq "$(K get pvc mysql-pvc -n $Ns -o 'jsonpath={.metadata.uid}')")
    $lu = $null
    for ($i = 0; $i -lt 30 -and -not $lu; $i++) {
        try { $lu = Appel GET "/entreprise/get/$($temoin.id)" } catch { Start-Sleep -Seconds 4 }
    }
    Verifier 'Donnée toujours présente après remplacement' ($lu.nom -eq "Persistance $id") "$($lu.nom)"

    Titre 'B. Résilience du backend'
    $b1 = Attendre-Pod 'backend'
    Dire "Pod backend avant : $b1"
    Fermer-Port $pfB
    $chrono = Get-Date
    Dire (K delete pod $b1 -n $Ns)
    $b2 = Attendre-Pod 'backend' $b1
    Verifier 'Nouveau Pod backend prêt' ([bool]$b2) "$b2, en $([int]((Get-Date) - $chrono).TotalSeconds) secondes"
    $pfB = Ouvrir-Port 'backend' 8080 8080
    $lu = Appel GET "/entreprise/get/$($temoin.id)"
    Verifier 'API de nouveau opérationnelle' ($lu.id -eq $temoin.id)
    Dire "La ligne 'Persistance $id' est laissée dans la base comme preuve."
    }

    Titre 'Journaux et état'
    $err = @(K logs deployment/backend -n $Ns -c backend | Select-String -Pattern '\sERROR\s')
    Verifier 'Aucune ligne ERROR dans le backend actuel' ($err.Count -eq 0) "($($err.Count))"
    Montrer get 'pods,services,pvc' -n $Ns
    Montrer describe pods -n $Ns -l app.kubernetes.io/name=backend
} catch {
    $script:Echecs++
    Dire "[ECHEC] Test interrompu : $($_.Exception.Message)" 'Red'
    Montrer get pods -n $Ns
    Montrer logs deployment/backend -n $Ns -c backend --tail=60
    if ($ids.Count) { Dire "Lignes de test restées dans la base : $(($ids.Keys | ForEach-Object { "$_ id $($ids[$_])" }) -join ', ')" 'Yellow' }
} finally {
    Fermer-Port $pfB; Fermer-Port $pfF
}
Dire ''
if ($script:Echecs -eq 0) { Dire "TOUS LES TESTS SONT REUSSIS. Journal : $script:Journal" 'Green'; exit 0 }
Dire "$script:Echecs ECHEC(S). Journal : $script:Journal" 'Red'; exit 1
