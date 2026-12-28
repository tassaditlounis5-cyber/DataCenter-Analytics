# DataCenter Analytics

**Supervision de 240 serveurs sur trois sites · Alger, Oran et Tizi Ouzou**

![SQL Server](https://img.shields.io/badge/SQL_Server-2025-922B33) ![SSIS](https://img.shields.io/badge/SSIS-ETL-146C60) ![SSAS](https://img.shields.io/badge/SSAS-OLAP-224B78) ![Power BI](https://img.shields.io/badge/Power_BI-Dashboards-F2C811)

**Quelles salles inspecter en premier quand 52 salles sur 60 n’ont aucun contrôle de refroidissement enregistré ?** Ce projet croise les relevés des serveurs et les interventions consignées dans un fichier CSV pour orienter les prochaines inspections.

[Supervision par salle](captures/02_supervision.png) · [Qualité des données](captures/03_qualite_etl.png) · [Requêtes SQL](sql/09_requetes_analytiques.sql) · [Guide d’installation](GUIDE.md)

![Vue générale dans Power BI avec les indicateurs de consommation, de température et de charge CPU](captures/01_vue_generale.png)

## Trois salles à inspecter en priorité

Dans ce scénario simulé de janvier à juin 2026, **9,94 % des relevés** dépassent au moins un seuil de température ou de charge CPU. Cette moyenne masque un écart important. Dans cinq salles, la proportion approche **73 %**. Elle reste inférieure à 15 % dans les autres.

| Salles | Ce que montrent les données | Prochaine vérification proposée |
|---|---|---|
| **SAL-012, SAL-025, SAL-048** | Alertes fréquentes et aucun contrôle enregistré | Mesurer la température ambiante près des baies lors des pics de charge. |
| **SAL-003, SAL-007** | Alertes fréquentes malgré des mesures ambiantes comparables à celles des autres salles contrôlées | Vérifier la circulation de l’air et comparer les relevés des serveurs d’une même baie. |

Ces observations servent à planifier les inspections. Une absence de mesure ne suffit pas à conclure à une panne de refroidissement.

## Les chiffres du semestre

| Indicateur | Résultat | Méthode |
|---|---:|---|
| Relevés de serveurs | 173 760 | 240 serveurs × 4 relevés par jour × 181 jours |
| Énergie informatique estimée | 418 379 kWh | Somme des puissances en kW multipliées par 6 h |
| Température moyenne des serveurs | 30,86 °C | Moyenne des températures relevées sur les équipements |
| Charge CPU moyenne | 56,70 % | Moyenne des relevés de charge |
| Couverture des contrôles | 13,33 % | 8 salles avec au moins un contrôle valide sur 60 |

[Voir les calculs SQL](sql/09_requetes_analytiques.sql) · [Explorer les contrôles de refroidissement](captures/04_refroidissement.png)

## De la collecte au tableau de bord

```mermaid
flowchart TD
    A["SQL Server · Relevés des serveurs"] --> C["SSIS · Extraction"]
    B["CSV · Contrôles des salles"] --> C
    C --> D["Staging · Contrôle qualité"]
    D -->|Lignes invalides| E["Quarantaine avec motif"]
    D -->|Données validées| F["Entrepôt en constellation"]
    F --> G["Cube SSAS"]
    G --> H["Power BI · Analyse multidimensionnelle"]
    F --> I["Power BI · Supervision"]
    D --> I
```

### Éviter de compter plusieurs fois la même mesure

Un relevé concerne **un serveur à une heure donnée**. Un contrôle de refroidissement concerne **une salle à une date donnée**. Une jointure directe par salle répéterait chaque contrôle pour tous les relevés correspondants.

La [requête Q5](sql/09_requetes_analytiques.sql) calcule donc les deux moyennes séparément, par salle et par jour, avant de les comparer. Seuls les jours disposant des deux types de mesure entrent dans le calcul de l’écart.

<details>
<summary>Voir le modèle en constellation et le rapport connecté au cube</summary>

![Deux tables de faits qui partagent les dimensions Date et Salle](captures/08_constellation.png)

![Analyse multidimensionnelle dans Power BI à partir du cube SSAS](captures/05_analyse_cube.png)

</details>

### Suivre les anomalies du fichier CSV

Sur **100 lignes** reçues, le traitement charge **95 contrôles**, écarte **1 doublon** et place **4 lignes en quarantaine**. Les motifs sont une salle inconnue, une date ambiguë, une énergie négative et une référence en conflit.

Par exemple, le traitement isole la date `03-04-2026` pour éviter de choisir arbitrairement entre le 3 avril et le 4 mars. Le fichier source reste intact.

[Consulter les règles de qualité](sql/06_vue_controle_qualite.sql) · [Voir le journal d’exécution](captures/07_journal.png)

## Analyse SQL · Distinguer les pics des alertes récurrentes

Une salle peut accumuler plusieurs alertes en quelques heures. Pour repérer celles où le problème revient régulièrement, la [requête de priorisation](sql/10_priorites.sql) compte les **jours distincts avec une alerte thermique** parmi les salles sans contrôle enregistré.

```sql
SELECT s.Code_Salle,
       COUNT(DISTINCT f.DateKey) AS Jours_observes,
       COUNT(DISTINCT CASE WHEN f.Alerte_Temp = 1
                           THEN f.DateKey END) AS Jours_alerte
FROM dbo.Dim_Salle AS s
JOIN dbo.Fait_Releve AS f ON f.SalleKey = s.SalleKey
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Fait_Refroidissement AS c
    WHERE c.SalleKey = s.SalleKey
)
GROUP BY s.Code_Salle
ORDER BY Jours_alerte DESC, s.Code_Salle;
```

**Exemple de lecture** — Douze alertes le lundi comptent pour un jour. Une alerte chaque jour du lundi au vendredi compte pour cinq jours. Cet indicateur mesure la récurrence et complète le taux global, qui inclut aussi les alertes CPU.

## Reproduire les résultats

Pour parcourir le projet sans installer les outils Microsoft, ouvrir les [captures des rapports et des traitements](captures/).

Pour exécuter la chaîne, utiliser une instance de démonstration dédiée. Le chargement complet remplace les données des tables cibles.

1. Créer les bases avec les scripts 01 à 07 du dossier [sql](sql/) dans l’ordre indiqué par le [guide](GUIDE.md).
2. Ouvrir le [projet SSIS](etl/ETL_DataCenter/) dans Visual Studio. Adapter les connexions SQL Server et le chemin du [CSV](data/controles_refroidissement_externes.csv), puis exécuter [00_Master.dtsx](etl/ETL_DataCenter/ETL_DataCenter/00_Master.dtsx).
3. Lancer [11_validation.sql](sql/11_validation.sql) dans SSMS. Le résultat attendu est `OK`. En cas d’écart, consulter le journal SSIS.
4. Exécuter les [analyses générales](sql/09_requetes_analytiques.sql) et le [classement des salles](sql/10_priorites.sql) directement sur l’entrepôt.
5. Ouvrir [Dashboard_DataCenter.pbix](dashboard/Dashboard_DataCenter.pbix) pour la supervision. Pour [Dashboard_Cube.pbix](dashboard/Dashboard_Cube.pbix), déployer et traiter le [cube SSAS](cube/Cube_DataCenter/) en suivant le guide.

## Limites et prolongements

Le [générateur de données](sql/02_alimentation_OLTP.sql) introduit volontairement une hausse de température dans cinq salles. Les retrouver permet de vérifier la logique de détection sur ce scénario. Avec un relevé toutes les six heures, des pics courts peuvent passer inaperçus et la consommation reste une estimation.

Une prochaine étape serait de collecter des mesures ambiantes dans les trois salles prioritaires, puis de comparer les jours d’alerte avant et après intervention à charge CPU comparable.

[Crédits du projet](CREDITS.md)
