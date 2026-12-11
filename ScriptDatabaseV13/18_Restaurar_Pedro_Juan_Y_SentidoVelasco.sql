-- ============================================================================
-- Script 18: Restaurar usuarios Pedro y Juan y corregir Sentido en Velasco/Libertad
-- ============================================================================
USE VisorDatosSIG;
GO

UPDATE dbo.Usuarios
SET Activo = 1
WHERE Login IN (N'Pedro', N'Juan');

UPDATE dbo.Usuarios
SET Activo = 0
WHERE Login IN (N'carlos.mendez', N'sofia.vargas');

-- Corregir sentido vial de Calle Velasco (IdVia=89) y tramo inicial Libertad (IdVia=51)
UPDATE dbo.Vias
SET Sentido = 1
WHERE IdVia IN (89, 51);
GO
