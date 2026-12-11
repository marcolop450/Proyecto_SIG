USE VisorDatosSIG;
GO

-- 1. Columna Sentido en dbo.Vias (0 = doble sentido, 1 = un solo sentido OSM)
IF COL_LENGTH(N'dbo.Vias', N'Sentido') IS NULL
BEGIN
    ALTER TABLE dbo.Vias ADD Sentido TINYINT NOT NULL CONSTRAINT DF_Vias_Sentido DEFAULT(0);
END;
GO

UPDATE dbo.Vias SET Sentido = 0;
UPDATE dbo.Vias SET Sentido = 1 WHERE OBJECTID IN (1, 7, 16, 23, 24, 25, 26, 28, 35, 37, 48, 50, 71, 86, 104, 127, 160, 161, 166, 167, 169, 170, 172, 174, 175, 176, 179, 180, 181, 182, 183, 185, 186, 187, 190, 191, 193, 194, 195, 196, 198, 199, 200, 201, 202, 203, 205, 206, 207, 208, 221, 255, 423, 560, 563, 568, 572, 573, 594, 608, 611, 641, 642, 643, 644);
GO

-- 2. Rol Reconexion para Juan
DECLARE @IdJuan INT = (SELECT TOP 1 IdUsuario FROM dbo.Usuarios WHERE Login = N'Juan');
DECLARE @IdRolRecon INT = (SELECT TOP 1 IdRol FROM dbo.Roles WHERE NombreRol = N'Reconexion');
IF @IdJuan IS NOT NULL AND @IdRolRecon IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.UsuariosRoles WHERE IdUsuario = @IdJuan AND IdRol = @IdRolRecon)
BEGIN
    INSERT INTO dbo.UsuariosRoles (IdUsuario, IdRol) VALUES (@IdJuan, @IdRolRecon);
END;
GO

-- 3. Permisos de MenuOpciones y UsuarioMenu para operador y consultor
INSERT dbo.UsuarioMenu(IdUsuario, IdMenu, PuedeVer, PuedeCrear, PuedeEditar, PuedeEliminar)
SELECT u.IdUsuario, m.IdMenu, 1, 1, 1, 0
FROM dbo.Usuarios u CROSS JOIN dbo.MenuOpciones m
WHERE u.Login = N'operador' AND m.Estado = 1
  AND NOT EXISTS(SELECT 1 FROM dbo.UsuarioMenu x WHERE x.IdUsuario = u.IdUsuario AND x.IdMenu = m.IdMenu);

INSERT dbo.UsuarioMenu(IdUsuario, IdMenu, PuedeVer)
SELECT u.IdUsuario, m.IdMenu, 1
FROM dbo.Usuarios u CROSS JOIN dbo.MenuOpciones m
WHERE u.Login = N'consultor' AND m.NombreMenu IN (N'Dashboard', N'Visualización General')
  AND NOT EXISTS(SELECT 1 FROM dbo.UsuarioMenu x WHERE x.IdUsuario = u.IdUsuario AND x.IdMenu = m.IdMenu);
GO

-- 4. Sembrar 4 ordenes de Reconexion pendientes para Juan si no tiene
DECLARE @IdJuanR INT = (SELECT TOP 1 IdUsuario FROM dbo.Usuarios WHERE Login = N'Juan');
IF @IdJuanR IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Asignaciones WHERE IdUsuario = @IdJuanR AND TipoActividad = N'Reconexion' AND Estado = N'Pendiente')
BEGIN
    INSERT INTO dbo.Asignaciones (IdUsuario, TipoActividad, FechaAsignacion, Estado, PuntoPartidaLat, PuntoPartidaLon, CantidadPuntos, DistanciaTotalM)
    VALUES (@IdJuanR, N'Reconexion', SYSDATETIME(), N'Pendiente', -16.37971016, -60.96092220, 4, 980.0);
    DECLARE @IdAsigR INT = SCOPE_IDENTITY();
    ;WITH ReconDisponibles AS (
        SELECT TOP 4 ROW_NUMBER() OVER(ORDER BY (POWER(Latitud + 16.37971, 2) + POWER(Longitud + 60.96092, 2))) AS Num,
               IdCodigo, CodFijo, Nombre, Latitud, Longitud
        FROM dbo.CodigosFijos
        WHERE Estado = 3 AND Latitud IS NOT NULL AND Longitud IS NOT NULL
    )
    INSERT INTO dbo.DetalleAsignacion (IdAsignacion, OrdenSecuencia, IdCodigo, CodFijo, NombreTitular, DestinoLat, DestinoLon, EstadoOrden)
    SELECT @IdAsigR, Num, IdCodigo, CodFijo, COALESCE(Nombre, N'ABONADO CORTADO'), Latitud, Longitud, N'Pendiente' FROM ReconDisponibles;
END;
GO

-- 5. Telemetria de monitoreo 2026-09-26 para Pedro alineada sobre calles reales
DECLARE @IdPedro INT = (SELECT TOP 1 IdUsuario FROM dbo.Usuarios WHERE Login = N'Pedro');
IF @IdPedro IS NOT NULL
BEGIN
    DELETE FROM dbo.SeguimientoGPS WHERE IdUsuario = @IdPedro AND CAST(FechaHora AS DATE) = '2026-09-26';
    INSERT INTO dbo.SeguimientoGPS (IdUsuario, FechaHora, Latitud, Longitud, Velocidad, Rumbo, PrecisionGPS, EstadoOperativo)
    VALUES
    (@IdPedro, '2026-09-26 08:30:00', -16.379631, -60.961103, 18.5, 45, 4.0, N'1/21 - Inicio de recorrido por dbo.Vias'),
    (@IdPedro, '2026-09-26 08:31:27', -16.380016, -60.961292, 19.5, 45, 4.0, N'2/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:32:54', -16.380412, -60.961463, 19.5, 45, 4.0, N'3/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:34:21', -16.380784, -60.960922, 19.5, 45, 4.0, N'4/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:35:48', -16.379404, -60.960995, 19.5, 45, 4.0, N'5/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:37:15', -16.378910, -60.962066, 0.0, 45, 4.0, N'Detenido en Corte 95'),
    (@IdPedro, '2026-09-26 08:38:42', -16.378689, -60.962411, 19.5, 45, 4.0, N'7/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:40:09', -16.378658, -60.962493, 19.5, 45, 4.0, N'8/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:41:36', -16.378418, -60.963089, 19.5, 45, 4.0, N'9/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:43:03', -16.378032, -60.963787, 19.5, 45, 4.0, N'10/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:44:30', -16.377963, -60.963918, 19.5, 45, 4.0, N'11/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:45:57', -16.377604, -60.964745, 19.5, 45, 4.0, N'12/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:47:24', -16.378148, -60.965032, 0.0, 45, 4.0, N'Detenido en Corte 97 (Cod. 1702 ESPINOZA ETANISLAO)'),
    (@IdPedro, '2026-09-26 08:48:51', -16.378628, -60.965286, 0.0, 45, 4.0, N'Detenido en Corte 97 (Cod. 1702 ESPINOZA ETANISLAO)'),
    (@IdPedro, '2026-09-26 08:50:18', -16.379064, -60.964369, 19.5, 45, 4.0, N'15/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:51:45', -16.378124, -60.963836, 19.5, 45, 4.0, N'16/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:53:12', -16.378032, -60.963787, 19.5, 45, 4.0, N'17/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:54:39', -16.377170, -60.963387, 19.5, 45, 4.0, N'18/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:56:06', -16.377073, -60.963355, 19.5, 45, 4.0, N'19/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:57:33', -16.376994, -60.963398, 19.5, 45, 4.0, N'20/21 - En recorrido por red vial dbo.Vias'),
    (@IdPedro, '2026-09-26 08:59:00', -16.376994, -60.963472, 0.0, 45, 4.0, N'21/21 - Detenido en Corte 99');
END;
GO