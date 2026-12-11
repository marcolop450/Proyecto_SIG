-- ============================================================================
-- Script 15: Telemetria GPS de Reconexion para Juan en fecha 2026-09-26
-- Permite reproducir recorrido de reconexiones en Monitoreo de Personal
-- ============================================================================
USE VisorDatosSIG;
GO

DECLARE @IdJuan INT = (SELECT TOP 1 IdUsuario FROM dbo.Usuarios WHERE Login = N'Juan');
DECLARE @IdAsig INT = (
    SELECT TOP 1 IdAsignacion
    FROM dbo.Asignaciones
    WHERE IdUsuario = @IdJuan AND TipoActividad = N'Reconexion'
    ORDER BY IdAsignacion DESC
);

IF @IdJuan IS NOT NULL
BEGIN
    DELETE FROM dbo.SeguimientoGPS
    WHERE IdUsuario = @IdJuan
      AND CAST(FechaHora AS DATE) = '2026-09-26';

    DECLARE @D1 INT = (SELECT TOP 1 IdDetalle FROM dbo.DetalleAsignacion WHERE IdAsignacion = @IdAsig AND OrdenSecuencia = 1);
    DECLARE @D2 INT = (SELECT TOP 1 IdDetalle FROM dbo.DetalleAsignacion WHERE IdAsignacion = @IdAsig AND OrdenSecuencia = 2);
    DECLARE @D3 INT = (SELECT TOP 1 IdDetalle FROM dbo.DetalleAsignacion WHERE IdAsignacion = @IdAsig AND OrdenSecuencia = 3);
    DECLARE @D4 INT = (SELECT TOP 1 IdDetalle FROM dbo.DetalleAsignacion WHERE IdAsignacion = @IdAsig AND OrdenSecuencia = 4);
    DECLARE @D5 INT = (SELECT TOP 1 IdDetalle FROM dbo.DetalleAsignacion WHERE IdAsignacion = @IdAsig AND OrdenSecuencia = 5);
    DECLARE @D6 INT = (SELECT TOP 1 IdDetalle FROM dbo.DetalleAsignacion WHERE IdAsignacion = @IdAsig AND OrdenSecuencia = 6);

    INSERT INTO dbo.SeguimientoGPS
        (IdUsuario, IdAsignacion, FechaHora, Latitud, Longitud, Velocidad, Rumbo, PrecisionGPS, EstadoOperativo, IdDetalleActual)
    VALUES
        (@IdJuan, @IdAsig, '2026-09-26 09:00:00', -16.378058, -60.963800,  0.0,   0.0, 4.0, N'Inicio de recorrido Reconexión', NULL),
        (@IdJuan, @IdAsig, '2026-09-26 09:03:00', -16.377767, -60.963575,  0.0,  35.0, 4.0, N'Detenido en Reconexión 1', @D1),
        (@IdJuan, @IdAsig, '2026-09-26 09:06:00', -16.377170, -60.963387, 18.5, 340.0, 5.0, N'En recorrido hacia Reconexión 2', @D2),
        (@IdJuan, @IdAsig, '2026-09-26 09:09:00', -16.376445, -60.964630,  0.0, 290.0, 4.0, N'Detenido en Reconexión 2', @D2),
        (@IdJuan, @IdAsig, '2026-09-26 09:12:00', -16.377956, -60.963864, 20.0, 155.0, 5.0, N'En recorrido hacia Reconexión 3', @D3),
        (@IdJuan, @IdAsig, '2026-09-26 09:15:00', -16.378770, -60.964010, 17.5, 195.0, 4.5, N'En recorrido hacia Reconexión 3', @D3),
        (@IdJuan, @IdAsig, '2026-09-26 09:18:00', -16.379338, -60.963644,  0.0, 160.0, 4.0, N'Detenido en Reconexión 3', @D3),
        (@IdJuan, @IdAsig, '2026-09-26 09:21:00', -16.379080, -60.963150, 19.0,  65.0, 4.5, N'En recorrido hacia Reconexión 4', @D4),
        (@IdJuan, @IdAsig, '2026-09-26 09:24:00', -16.378822, -60.962926,  0.0,  45.0, 4.0, N'Detenido en Reconexión 4', @D4),
        (@IdJuan, @IdAsig, '2026-09-26 09:27:00', -16.378680, -60.962550, 18.0,  60.0, 5.0, N'En recorrido hacia Reconexión 5', @D5),
        (@IdJuan, @IdAsig, '2026-09-26 09:30:00', -16.378538, -60.962226,  0.0,  65.0, 4.0, N'Detenido en Reconexión 5', @D5),
        (@IdJuan, @IdAsig, '2026-09-26 09:33:00', -16.378460, -60.962200, 12.0,  15.0, 4.5, N'En recorrido hacia Reconexión 6', @D6),
        (@IdJuan, @IdAsig, '2026-09-26 09:36:00', -16.378399, -60.962176,  0.0,  15.0, 4.0, N'Detenido en Reconexión 6', @D6),
        (@IdJuan, @IdAsig, '2026-09-26 09:39:00', -16.378058, -60.963800, 19.5, 285.0, 4.0, N'Fin de jornada Reconexión', NULL);
END;
GO
