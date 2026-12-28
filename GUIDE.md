# Installation et résultats de référence

## Contenu du dépôt

| Dossier | Contenu |
|---|---|
| `data/` | Contrôles de refroidissement (CSV d'origine, non modifié) |
| `sql/` | Création et alimentation des bases, contrôles qualité, requêtes |
| `etl/` | Projet SSIS |
| `cube/` | Projet SSAS |
| `dashboard/` | Rapports Power BI |
| `captures/` | Images du projet |

## Modèle de données

### Base opérationnelle (OLTP)

| Table | Contenu principal |
|---|---|
| `Site` | nom et ville |
| `Salle` | code, nom, surface, type de refroidissement |
| `Baie` | code, capacité en U, puissance maximale |
| `Serveur` | code, modèle, rôle, nombre de cœurs, seuils d'alerte |
| `Releve` | date et heure, charge CPU, température, puissance |

Un site contient des salles, une salle des baies, une baie des serveurs, et chaque serveur produit des relevés. Les valeurs incohérentes sont refusées par des contraintes (`CHECK`, `UNIQUE`, clés étrangères).

### Entrepôt de données

| Table | Grain ou rôle |
|---|---|
| `Fait_Releve` | un relevé d'un serveur à une date et une heure |
| `Fait_Refroidissement` | un contrôle de refroidissement d'une salle |
| `Dim_Date` | dimension partagée par les deux faits |
| `Dim_Salle` | dimension partagée par les deux faits (avec le site) |
| `Dim_Serveur` | serveur, baie et seuils |

Les deux faits n'ont pas le même grain — ils sont agrégés séparément avant d'être comparés, pour éviter le double comptage.

![Schéma en constellation](captures/08_constellation.png)

## Exécution

### 1. Bases de données (SSMS)

Exécuter les scripts du dossier `sql/` dans cet ordre, sur une installation vierge :

1. `01_creation_OLTP.sql`
2. `02_alimentation_OLTP.sql`
3. `03_sites_et_caracteristiques.sql`
4. `04_creation_Staging.sql`
5. `05_tables_Staging_OLTP.sql`
6. `06_vue_controle_qualite.sql`
7. `07_creation_DW.sql`

### 2. ETL (Visual Studio)

Ouvrir le projet dans `etl/`. Le chemin par défaut est `C:\DataCenter-Analytics\data`. Si le dépôt est ailleurs, modifier la connexion `CSV_Refroidissement` pour qu'elle pointe vers le fichier du dossier `data/`, vérifier les connexions à `localhost`, puis exécuter `00_Master.dtsx`.

| Package | Rôle |
|---|---|
| `00_Master` | lance les trois packages dans l'ordre |
| `01_Extract` | vide le staging puis copie les tables `Site`, `Salle`, `Baie`, `Serveur` et `Releve` |
| `02_Clean` | lit le CSV, harmonise les valeurs et trie les lignes — valides, doublons, quarantaine |
| `03_Load_DW` | charge les dimensions puis les faits |

Dans `03_Load_DW`, des transformations **Recherche** retrouvent les clés des dimensions, et une **Colonne dérivée** calcule la clé de date, l'heure, l'énergie (puissance × 6 h) et les deux alertes (température et CPU au-dessus du seuil du serveur).

Chaque traitement est enregistré dans `etl.Journal_Execution` (début, fin, lignes lues et chargées, statut). Un gestionnaire d'erreurs marque l'exécution « Échec » en cas de problème. Le chargement est complet — on peut le relancer sans créer de doublons.

![Package 03_Load_DW exécuté avec succès](captures/06_etl_chargement.png)

![Journal d'exécution des trois traitements](captures/07_journal.png)

### 3. Cube

Vérifier le compte du service SSAS avant de lancer `sql/08_autorisation_SSAS.sql` qui lui accorde la lecture de l’entrepôt. Ensuite, ouvrir le projet dans `cube/`, puis le déployer et le traiter.

| Hiérarchie | Niveaux |
|---|---|
| Temps | Année > Trimestre > Mois > Jour |
| Lieu | Site > Salle |
| Matériel | Baie > Serveur |

Mesures calculées — température moyenne, CPU moyen, puissance moyenne, température ambiante moyenne, humidité moyenne et **taux d'alertes** (part des relevés en alerte).

### 4. Tableaux de bord

- `Dashboard_Cube.pbix` — indicateurs et analyses, connecté en direct au cube ;
- `Dashboard_DataCenter.pbix` — supervision, refroidissement, qualité et ETL, sur l'entrepôt.

Les requêtes analytiques sont dans `sql/09_requetes_analytiques.sql`.

## Analyses

Le script `09_requetes_analytiques.sql` répond à cinq questions :

1. Comment évoluent la charge, la température et l'énergie par site et par mois ?
2. Quelles sont les 10 salles à surveiller ?
3. Quels serveurs déclenchent le plus d'alertes de température ?
4. Quel est le bilan des contrôles de refroidissement par salle ?
5. Quel écart existe entre la température des équipements et la température ambiante ?

## Volumes attendus

| Élément | Nombre |
|---|---|
| Sites / salles / baies / serveurs | 3 / 60 / 120 / 240 |
| Relevés | 173 760 |
| Lignes du CSV | 100 |
| Contrôles valides / doublons / quarantaine | 95 / 1 / 4 |

## Qualité des données

Les lignes en double sont écartées. Les lignes invalides (salle inconnue, date illisible, énergie négative, référence en conflit, etc.) sont placées dans `etl.Quarantaine` avec leur motif. Une énergie absente est conservée et signalée.

## Indicateurs clés (janvier à juin 2026)

| Indicateur | Valeur |
|---|---|
| Énergie IT estimée | 418 379 kWh |
| Température moyenne des serveurs | 30,86 °C |
| Charge CPU moyenne | 56,70 % |
| Taux d'alertes | 9,94 % |

Les salles SAL-012, SAL-025, SAL-003, SAL-007 et SAL-048 ont des taux d'alertes nettement supérieurs aux autres — ce sont les premières à inspecter.

## Tableaux de bord en images

### Supervision technique

![Supervision technique](captures/02_supervision.png)

### Qualité et ETL

![Qualité et ETL](captures/03_qualite_etl.png)

### Refroidissement

![Refroidissement](captures/04_refroidissement.png)

### Analyse connectée au cube

![Power BI connecté au cube](captures/05_analyse_cube.png)

## Recommandations

1. **Inspecter en priorité les salles SAL-012, 025, 003, 007 et 048.** Leur taux d'alertes avoisine 73 %, contre moins de 15 % ailleurs. SAL-003 et SAL-007, qui ont des contrôles, n'ont pas une ambiante plus élevée que les autres — il faut vérifier la circulation de l'air au niveau des baies.
2. **Mieux répartir la charge dans la journée.** Le CPU moyen est d'environ 67 % à 12 h et 18 h contre 47 % à 0 h et 6 h — les traitements non urgents peuvent être déplacés la nuit.
3. **Préparer le refroidissement avant l'été.** La température moyenne passe de 29,6 °C en janvier à 32,1 °C en juin.
4. **Étendre les contrôles de refroidissement** à toutes les salles — seules SAL-001 à SAL-008 sont couvertes.

## Limites

- Les données de l'OLTP sont simulées, y compris les anomalies de certaines salles.
- Il y a un relevé toutes les 6 heures ; l'énergie est estimée par puissance × 6 h.
- Les contrôles de refroidissement sont ponctuels et ne couvrent que les salles SAL-001 à SAL-008.
- Le chargement est complet et non incrémental.
