USE DataCenter_DW;
GO
-- Quelle part des salles de chaque site a au moins un controle ?
WITH Controles AS (
    SELECT SalleKey, COUNT(*) AS Nb
    FROM dbo.Fait_Refroidissement
    GROUP BY SalleKey
)
SELECT s.Site, COUNT(*) AS Salles, COUNT(c.SalleKey) AS Salles_controlees,
       COUNT(*) - COUNT(c.SalleKey) AS Sans_controle,
       ROUND(100.0 * COUNT(c.SalleKey) / COUNT(*), 2) AS Couverture_pct
FROM dbo.Dim_Salle s
LEFT JOIN Controles c ON c.SalleKey = s.SalleKey
GROUP BY s.Site
ORDER BY Couverture_pct, s.Site;

-- Quelles salles sans controle cumulent le plus de jours avec alerte thermique ?
SELECT s.Site, s.Code_Salle,
       COUNT(DISTINCT f.DateKey) AS Jours_observes,
       COUNT(DISTINCT CASE WHEN f.Alerte_Temp = 1 THEN f.DateKey END) AS Jours_alerte,
       ROUND(100.0 * COUNT(DISTINCT CASE WHEN f.Alerte_Temp = 1 THEN f.DateKey END)
             / COUNT(DISTINCT f.DateKey), 2) AS Jours_alerte_pct
FROM dbo.Dim_Salle s
JOIN dbo.Fait_Releve f ON f.SalleKey = s.SalleKey
WHERE NOT EXISTS (SELECT 1 FROM dbo.Fait_Refroidissement c WHERE c.SalleKey = s.SalleKey)
GROUP BY s.Site, s.Code_Salle
ORDER BY Jours_alerte DESC, s.Code_Salle;
