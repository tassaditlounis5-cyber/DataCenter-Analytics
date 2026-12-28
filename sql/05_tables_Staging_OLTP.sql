/* 05 - Tables de staging pour les donnees de l'OLTP */
USE DataCenter_Staging;
GO
DROP TABLE IF EXISTS stg.Site, stg.Salle, stg.Baie, stg.Serveur, stg.Releve;
GO
CREATE TABLE stg.Site (SiteID INT, Nom_Site NVARCHAR(50), Ville NVARCHAR(50));
CREATE TABLE stg.Salle (
    SalleID INT, Code_Salle CHAR(7), Nom_Salle NVARCHAR(50), SiteID INT,
    Surface_m2 INT, Type_Refroidissement NVARCHAR(30));
CREATE TABLE stg.Baie (
    BaieID INT, Code_Baie VARCHAR(10), SalleID INT,
    Capacite_U INT, Puissance_Max_kW DECIMAL(5,2));
CREATE TABLE stg.Serveur (
    ServeurID INT, Code_Serveur VARCHAR(10), BaieID INT,
    Seuil_Temp_C DECIMAL(5,2), Seuil_CPU DECIMAL(5,2),
    Modele NVARCHAR(50), Role_Serveur NVARCHAR(30), Nb_Coeurs INT);
CREATE TABLE stg.Releve (
    ReleveID BIGINT, ServeurID INT, Date_Heure DATETIME2(0),
    Charge_CPU DECIMAL(5,2), Temperature_C DECIMAL(5,2), Puissance_kW DECIMAL(6,3));
GO
SELECT name AS Table_staging FROM sys.tables
WHERE schema_id = SCHEMA_ID('stg') ORDER BY name;   /* 7 tables attendues */
