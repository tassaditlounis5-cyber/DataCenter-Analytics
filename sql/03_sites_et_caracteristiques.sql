/* 03 - Table Site et caracteristiques des salles, baies et serveurs
   (a executer apres 01 et 02). */
USE DataCenter_OLTP;
GO
IF OBJECT_ID('dbo.Site') IS NULL
CREATE TABLE dbo.Site (
    SiteID   INT IDENTITY(1,1) PRIMARY KEY,
    Nom_Site NVARCHAR(50) NOT NULL UNIQUE,
    Ville    NVARCHAR(50) NOT NULL
);
GO
IF COL_LENGTH('dbo.Salle','SiteID') IS NULL
    ALTER TABLE dbo.Salle ADD SiteID INT NULL REFERENCES dbo.Site(SiteID);
IF COL_LENGTH('dbo.Salle','Surface_m2') IS NULL
    ALTER TABLE dbo.Salle ADD Surface_m2 INT NULL CHECK (Surface_m2 > 0),
        Type_Refroidissement NVARCHAR(30) NULL
        CHECK (Type_Refroidissement IN (N'Air', N'Eau glacée', N'Free cooling'));
IF COL_LENGTH('dbo.Baie','Capacite_U') IS NULL
    ALTER TABLE dbo.Baie ADD Capacite_U INT NULL CHECK (Capacite_U > 0),
        Puissance_Max_kW DECIMAL(5,2) NULL CHECK (Puissance_Max_kW > 0);
IF COL_LENGTH('dbo.Serveur','Modele') IS NULL
    ALTER TABLE dbo.Serveur ADD Modele NVARCHAR(50) NULL,
        Role_Serveur NVARCHAR(30) NULL,
        Nb_Coeurs INT NULL CHECK (Nb_Coeurs > 0);
GO
/* Les sites : la colonne Salle.Site devient une table a part */
IF COL_LENGTH('dbo.Salle','Site') IS NOT NULL
BEGIN
    EXEC('INSERT INTO dbo.Site (Nom_Site, Ville)
          SELECT DISTINCT s.Site, s.Site FROM dbo.Salle s
          WHERE NOT EXISTS (SELECT 1 FROM dbo.Site x WHERE x.Nom_Site = s.Site)');
    EXEC('UPDATE s SET SiteID = si.SiteID
          FROM dbo.Salle s JOIN dbo.Site si ON si.Nom_Site = s.Site');
    EXEC('ALTER TABLE dbo.Salle ALTER COLUMN SiteID INT NOT NULL');
    EXEC('ALTER TABLE dbo.Salle DROP COLUMN Site');
END
GO
/* Caracteristiques simulees */
UPDATE dbo.Salle SET
    Surface_m2 = 40 + (SalleID % 5) * 10,
    Type_Refroidissement = CHOOSE(SalleID % 3 + 1, N'Air', N'Eau glacée', N'Free cooling');
UPDATE dbo.Baie SET Capacite_U = 42, Puissance_Max_kW = 6;
UPDATE dbo.Serveur SET
    Modele = CHOOSE(ServeurID % 3 + 1, N'Dell R750', N'HPE DL380', N'Lenovo SR650'),
    Role_Serveur = CHOOSE(ServeurID % 4 + 1, N'Web', N'Base de données', N'Calcul', N'Stockage'),
    Nb_Coeurs = CHOOSE(ServeurID % 3 + 1, 16, 32, 64);
GO
/* Verification attendue : 3 sites, 60 salles, 240 serveurs, 173760 releves */
SELECT (SELECT COUNT(*) FROM dbo.Site) AS Sites,
       (SELECT COUNT(*) FROM dbo.Salle) AS Salles,
       (SELECT COUNT(*) FROM dbo.Serveur) AS Serveurs,
       (SELECT COUNT(*) FROM dbo.Releve) AS Releves;
SELECT TOP (5) s.Code_Salle, si.Nom_Site, s.Surface_m2, s.Type_Refroidissement
FROM dbo.Salle s JOIN dbo.Site si ON si.SiteID = s.SiteID ORDER BY s.Code_Salle;
