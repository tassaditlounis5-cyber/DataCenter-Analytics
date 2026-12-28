# DataCenter Analytics

**Version de LOUNIS Tassadit**

![SQL Server](https://img.shields.io/badge/SQL_Server-2025-9b2635) ![SSIS](https://img.shields.io/badge/SSIS-ETL-166b64) ![SSAS](https://img.shields.io/badge/SSAS-OLAP-274675) ![Power BI](https://img.shields.io/badge/Power_BI-Rapports-f1c343)

**Quelles salles faut-il inspecter en premier quand les contrôles de refroidissement sont incomplets ?** Ce projet croise les relevés de 240 serveurs avec les contrôles réalisés dans les salles de trois sites à Alger, Oran et Tizi Ouzou.

![Vue générale du tableau de bord Power BI](captures/01_vue_generale.png)

## Résultats du scénario

De janvier à juin 2026, les 173 760 relevés simulés donnent un taux d’alerte CPU ou température de **9,94 %**. Les contrôles de refroidissement disponibles ne couvrent que **8 salles sur 60**, soit **13,33 %**.

Parmi les cinq salles qui concentrent les alertes, **SAL-012, SAL-025 et SAL-048** n’ont aucun contrôle dans le fichier fourni. Ce sont de bonnes candidates pour une campagne de mesures. L’absence de contrôle ne prouve pas une panne.

## Apports de cette version

- [Analyse des priorités](sql/10_priorites.sql) — mesure de la couverture par site et classement des salles sans contrôle selon le nombre de jours en alerte thermique. Plusieurs alertes le même jour dans une salle comptent pour un seul jour.
- [Validation du chargement](sql/11_validation.sql) — vérification des volumes, de la période, de la fréquence des relevés et de la conversion des kW en kWh.
- [Guide de reproduction](GUIDE.md) — configuration, modèle de données, captures et limites du scénario.

Les deux analyses supplémentaires se consultent dans SQL Server. Les rapports Power BI conservent les visualisations du projet initial.

## Architecture

```mermaid
flowchart TD
  A["SQL Server · Relevés simulés"] --> C["SSIS · Extraction et nettoyage"]
  B["CSV · Contrôles de refroidissement"] --> C
  C --> D["Staging"]
  D --> E["Entrepôt en constellation"]
  D --> F["Quarantaine et journal"]
  E --> G["Cube SSAS"]
  E --> H["Power BI · Supervision"]
  G --> I["Power BI · Analyse du cube"]
  E --> J["SQL · Priorités et validation"]
```

## Reproduire l’analyse

1. Suivre le [guide d’installation](GUIDE.md) pour créer les bases avec les scripts 01 à 07 et configurer la connexion CSV dans SSIS.
2. Exécuter le package [00_Master](etl/ETL_DataCenter/ETL_DataCenter/00_Master.dtsx) sur une instance de démonstration dédiée. Le chargement complet remplace les données existantes.
3. Lancer le [script de validation](sql/11_validation.sql) dans SSMS. Le résultat attendu est `OK`. En cas d’écart, examiner le journal SSIS avant de poursuivre.
4. Exécuter les [requêtes de référence](sql/09_requetes_analytiques.sql) puis les [analyses complémentaires](sql/10_priorites.sql). Le cube est facultatif pour ces requêtes.

Les températures élevées de cinq salles sont introduites dans le [générateur de données](sql/02_alimentation_OLTP.sql). Le classement permet de vérifier que les indicateurs repèrent ces anomalies simulées.
