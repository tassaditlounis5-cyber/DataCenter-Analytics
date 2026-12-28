USE DataCenter_DW;
GO
-- Pour le jeu de demonstration uniquement. A lancer apres 00_Master.
IF (SELECT COUNT(*) FROM dbo.Dim_Salle) <> 60
    THROW 51001, '60 salles attendues.', 1;
IF (SELECT COUNT(*) FROM dbo.Dim_Serveur) <> 240
    THROW 51002, '240 serveurs attendus.', 1;
IF (SELECT COUNT(*) FROM dbo.Fait_Releve) <> 173760
    THROW 51003, '173760 releves attendus.', 1;
IF (SELECT COUNT(*) FROM dbo.Fait_Refroidissement) <> 95
    THROW 51004, '95 controles valides attendus.', 1;
IF (SELECT COUNT(DISTINCT SalleKey) FROM dbo.Fait_Refroidissement) <> 8
    THROW 51005, '8 salles controlees attendues.', 1;
IF EXISTS (SELECT 1 FROM dbo.Fait_Releve
           WHERE Heure NOT IN (0,6,12,18) OR DateKey NOT BETWEEN 20260101 AND 20260630
              OR Energie_kWh <> Puissance_kW * 6)
    THROW 51006, 'Horaire, date ou energie incoherente.', 1;
IF EXISTS (SELECT ServeurKey FROM dbo.Fait_Releve
           GROUP BY ServeurKey HAVING COUNT(*) <> 724)
    THROW 51007, '724 releves attendus par serveur.', 1;
SELECT 'OK' AS Validation;
