-- ============================================================================
-- Script 16: Limpieza de asignaciones duplicadas de Juan y telemetria UTF-8
-- Ejecutar con sqlcmd -f 65001 para preservar tildes UTF-8 correctamente
-- ============================================================================
USE VisorDatosSIG;
GO

DECLARE @IdJuan INT = (SELECT TOP 1 IdUsuario FROM dbo.Usuarios WHERE Login = N'Juan');
DECLARE @IdAsigActual INT = (
    SELECT TOP 1 IdAsignacion
    FROM dbo.Asignaciones
    WHERE IdUsuario = @IdJuan AND TipoActividad = N'Reconexion' AND Estado = N'Pendiente'
    ORDER BY IdAsignacion DESC
);

IF @IdJuan IS NOT NULL AND @IdAsigActual IS NOT NULL
BEGIN
    -- Marcar asignaciones anteriores como Reemplazada para no duplicar 1, 1, 2, 2...
    UPDATE d
    SET d.EstadoOrden = N'Reemplazada'
    FROM dbo.DetalleAsignacion d
    INNER JOIN dbo.Asignaciones a ON a.IdAsignacion = d.IdAsignacion
    WHERE a.IdUsuario = @IdJuan
      AND a.TipoActividad = N'Reconexion'
      AND a.IdAsignacion <> @IdAsigActual
      AND d.EstadoOrden = N'Pendiente';

    UPDATE dbo.Asignaciones
    SET Estado = N'Reemplazada'
    WHERE IdUsuario = @IdJuan
      AND TipoActividad = N'Reconexion'
      AND IdAsignacion <> @IdAsigActual
      AND Estado = N'Pendiente';

    -- Telemetria GPS limpia (solo inicio y paradas de asignacion, en UTF-8 y sin desvios por contramano)
    DELETE FROM dbo.SeguimientoGPS
    WHERE IdUsuario = @IdJuan
      AND CAST(FechaHora AS DATE) = '2026-09-26';

    DECLARE @D1 INT, @Lat1 FLOAT, @Lon1 FLOAT;
    DECLARE @D2 INT, @Lat2 FLOAT, @Lon2 FLOAT;
    DECLARE @D3 INT, @Lat3 FLOAT, @Lon3 FLOAT;
    DECLARE @D4 INT, @Lat4 FLOAT, @Lon4 FLOAT;
    DECLARE @D5 INT, @Lat5 FLOAT, @Lon5 FLOAT;
    DECLARE @D6 INT, @Lat6 FLOAT, @Lon6 FLOAT;

    SELECT TOP 1 @D1 = IdDetalle, @Lat1 = DestinoLat, @Lon1 = DestinoLon FROM dbo.DetalleAsignacion WHERE IdAsignacion = @IdAsigActual AND OrdenSecuencia = 1;
    SELECT TOP 1 @D2 = IdDetalle, @Lat2 = DestinoLat, @Lon2 = DestinoLon FROM dbo.DetalleAsignacion WHERE IdAsignacion = @IdAsigActual AND OrdenSecuencia = 2;
    SELECT TOP 1 @D3 = IdDetalle, @Lat3 = DestinoLat, @Lon3 = DestinoLon FROM dbo.DetalleAsignacion WHERE IdAsignacion = @IdAsigActual AND OrdenSecuencia = 3;
    SELECT TOP 1 @D4 = IdDetalle, @Lat4 = DestinoLat, @Lon4 = DestinoLon FROM dbo.DetalleAsignacion WHERE IdAsignacion = @IdAsigActual AND OrdenSecuencia = 4;
    SELECT TOP 1 @D5 = IdDetalle, @Lat5 = DestinoLat, @Lon5 = DestinoLon FROM dbo.DetalleAsignacion WHERE IdAsignacion = @IdAsigActual AND OrdenSecuencia = 5;
    SELECT TOP 1 @D6 = IdDetalle, @Lat6 = DestinoLat, @Lon6 = DestinoLon FROM dbo.DetalleAsignacion WHERE IdAsignacion = @IdAsigActual AND OrdenSecuencia = 6;

    INSERT INTO dbo.SeguimientoGPS
        (IdUsuario, IdAsignacion, FechaHora, Latitud, Longitud, Velocidad, Rumbo, PrecisionGPS, EstadoOperativo, IdDetalleActual)
    VALUES
        (@IdJuan, @IdAsigActual, '2026-09-26 09:00:00', -16.378058, -60.963800, 0.0, 0.0, 4.0, N'Inicio de recorrido Reconexión', NULL),
        (@IdJuan, @IdAsigActual, '2026-09-26 09:05:00', ISNULL(@Lat1, -16.377767), ISNULL(@Lon1, -60.963575), 0.0, 35.0, 4.0, N'Detenido en Reconexión 1', @D1),
        (@IdJuan, @IdAsigActual, '2026-09-26 09:11:00', ISNULL(@Lat2, -16.376445), ISNULL(@Lon2, -60.964630), 0.0, 290.0, 4.0, N'Detenido en Reconexión 2', @D2),
        (@IdJuan, @IdAsigActual, '2026-09-26 09:18:00', ISNULL(@Lat3, -16.379338), ISNULL(@Lon3, -60.963644), 0.0, 160.0, 4.0, N'Detenido en Reconexión 3', @D3),
        (@IdJuan, @IdAsigActual, '2026-09-26 09:24:00', ISNULL(@Lat4, -16.378822), ISNULL(@Lon4, -60.962926), 0.0, 45.0, 4.0, N'Detenido en Reconexión 4', @D4),
        (@IdJuan, @IdAsigActual, '2026-09-26 09:30:00', ISNULL(@Lat5, -16.378538), ISNULL(@Lon5, -60.962226), 0.0, 65.0, 4.0, N'Detenido en Reconexión 5', @D5),
        (@IdJuan, @IdAsigActual, '2026-09-26 09:36:00', ISNULL(@Lat6, -16.378399), ISNULL(@Lon6, -60.962176), 0.0, 15.0, 4.0, N'Detenido en Reconexión 6', @D6);
END;
GO
