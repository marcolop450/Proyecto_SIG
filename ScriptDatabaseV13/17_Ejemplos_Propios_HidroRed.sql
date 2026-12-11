-- ============================================================================
-- Script 17: Usuarios propios (carlos.mendez / sofia.vargas), asignaciones y
-- telemetria 2026-10-18 para el rediseno HidroRed SIG
-- Ejecutar con sqlcmd -f 65001
-- ============================================================================
USE VisorDatosSIG;
GO

-- 1. Crear o actualizar usuario Cortador: carlos.mendez / Carlos123!
IF NOT EXISTS (SELECT 1 FROM dbo.Usuarios WHERE Login = N'carlos.mendez')
BEGIN
    INSERT INTO dbo.Usuarios (Login, Nombre, PasswordHash, PasswordSalt, Iteraciones, Activo, FechaRegistro)
    VALUES (
        N'carlos.mendez',
        N'Carlos Méndez',
        0x85C22A0BF1EEE6334EB16D3CB499BFF6AE5CBE1A44174A5ACC16EF62D2D260D2,
        0xC4B1AC52A80D1C594308A12D7D3D78A1,
        100000,
        1,
        SYSDATETIME()
    );
END
ELSE
BEGIN
    UPDATE dbo.Usuarios
    SET Nombre = N'Carlos Méndez',
        PasswordHash = 0x85C22A0BF1EEE6334EB16D3CB499BFF6AE5CBE1A44174A5ACC16EF62D2D260D2,
        PasswordSalt = 0xC4B1AC52A80D1C594308A12D7D3D78A1,
        Iteraciones = 100000,
        Activo = 1
    WHERE Login = N'carlos.mendez';
END;

-- 2. Crear o actualizar usuario Reconectador/Lecturador: sofia.vargas / Sofia123!
IF NOT EXISTS (SELECT 1 FROM dbo.Usuarios WHERE Login = N'sofia.vargas')
BEGIN
    INSERT INTO dbo.Usuarios (Login, Nombre, PasswordHash, PasswordSalt, Iteraciones, Activo, FechaRegistro)
    VALUES (
        N'sofia.vargas',
        N'Sofía Vargas',
        0x4467442ED29978FC9AF216E8DAEEDB24768EAABB730EDDDEEEF47A60E4C375F8,
        0x24DCFC51718BEA396B8FC2E5780AFE83,
        100000,
        1,
        SYSDATETIME()
    );
END
ELSE
BEGIN
    UPDATE dbo.Usuarios
    SET Nombre = N'Sofía Vargas',
        PasswordHash = 0x4467442ED29978FC9AF216E8DAEEDB24768EAABB730EDDDEEEF47A60E4C375F8,
        PasswordSalt = 0x24DCFC51718BEA396B8FC2E5780AFE83,
        Iteraciones = 100000,
        Activo = 1
    WHERE Login = N'sofia.vargas';
END;

DECLARE @IdCarlos INT = (SELECT TOP 1 IdUsuario FROM dbo.Usuarios WHERE Login = N'carlos.mendez');
DECLARE @IdSofia INT = (SELECT TOP 1 IdUsuario FROM dbo.Usuarios WHERE Login = N'sofia.vargas');
DECLARE @IdPedro INT = (SELECT TOP 1 IdUsuario FROM dbo.Usuarios WHERE Login = N'Pedro');
DECLARE @IdJuan INT = (SELECT TOP 1 IdUsuario FROM dbo.Usuarios WHERE Login = N'Juan');
DECLARE @IdRolCortador INT = (SELECT TOP 1 IdRol FROM dbo.Roles WHERE NombreRol = N'Cortador');
DECLARE @IdRolRecon INT = (SELECT TOP 1 IdRol FROM dbo.Roles WHERE NombreRol = N'Reconexion');
DECLARE @IdRolLect INT = (SELECT TOP 1 IdRol FROM dbo.Roles WHERE NombreRol = N'Lecturador');

-- 3. Asignar roles exactos a carlos.mendez (Cortador) y sofia.vargas (Reconexion + Lecturador)
IF @IdCarlos IS NOT NULL AND @IdRolCortador IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.UsuariosRoles WHERE IdUsuario = @IdCarlos AND IdRol = @IdRolCortador)
BEGIN
    INSERT INTO dbo.UsuariosRoles (IdUsuario, IdRol) VALUES (@IdCarlos, @IdRolCortador);
END;

IF @IdSofia IS NOT NULL AND @IdRolRecon IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.UsuariosRoles WHERE IdUsuario = @IdSofia AND IdRol = @IdRolRecon)
BEGIN
    INSERT INTO dbo.UsuariosRoles (IdUsuario, IdRol) VALUES (@IdSofia, @IdRolRecon);
END;

IF @IdSofia IS NOT NULL AND @IdRolLect IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.UsuariosRoles WHERE IdUsuario = @IdSofia AND IdRol = @IdRolLect)
BEGIN
    INSERT INTO dbo.UsuariosRoles (IdUsuario, IdRol) VALUES (@IdSofia, @IdRolLect);
END;

-- 4. Copiar permisos de menu a los nuevos tecnicos (si no existen)
IF @IdCarlos IS NOT NULL AND @IdPedro IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.UsuarioMenu WHERE IdUsuario = @IdCarlos)
BEGIN
    INSERT INTO dbo.UsuarioMenu (IdUsuario, IdMenu, PuedeVer, PuedeCrear, PuedeEditar, PuedeEliminar)
    SELECT @IdCarlos, IdMenu, PuedeVer, PuedeCrear, PuedeEditar, PuedeEliminar
    FROM dbo.UsuarioMenu
    WHERE IdUsuario = @IdPedro;
END;

IF @IdSofia IS NOT NULL AND @IdJuan IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.UsuarioMenu WHERE IdUsuario = @IdSofia)
BEGIN
    INSERT INTO dbo.UsuarioMenu (IdUsuario, IdMenu, PuedeVer, PuedeCrear, PuedeEditar, PuedeEliminar)
    SELECT @IdSofia, IdMenu, PuedeVer, PuedeCrear, PuedeEditar, PuedeEliminar
    FROM dbo.UsuarioMenu
    WHERE IdUsuario = @IdJuan;
END;

-- 5. Desactivar los usuarios ejemplo del PowerPoint (Pedro y Juan) para que no se mezclen
UPDATE dbo.Usuarios
SET Activo = 0
WHERE Login IN (N'Pedro', N'Juan');

-- 6. Sembrar asignacion limpia de 8 Cortes para carlos.mendez (Estado = 2 reales)
IF @IdCarlos IS NOT NULL
BEGIN
    UPDATE d SET d.EstadoOrden = N'Reemplazada'
    FROM dbo.DetalleAsignacion d
    INNER JOIN dbo.Asignaciones a ON a.IdAsignacion = d.IdAsignacion
    WHERE a.IdUsuario = @IdCarlos AND a.TipoActividad = N'Corte' AND d.EstadoOrden = N'Pendiente';

    UPDATE dbo.Asignaciones
    SET Estado = N'Reemplazada'
    WHERE IdUsuario = @IdCarlos AND TipoActividad = N'Corte' AND Estado = N'Pendiente';

    INSERT INTO dbo.Asignaciones
        (IdUsuario, TipoActividad, FechaAsignacion, Estado, PuntoPartidaLat, PuntoPartidaLon, CantidadPuntos, DistanciaTotalM)
    VALUES
        (@IdCarlos, N'Corte', '2026-10-18 08:00:00', N'Pendiente', -16.375350, -60.960500, 8, 2850.0);

    DECLARE @AsigCarlos INT = SCOPE_IDENTITY();

    ;WITH TopCortes AS (
        SELECT TOP 8
            ROW_NUMBER() OVER (ORDER BY (POWER(Latitud - (-16.375350), 2) + POWER(Longitud - (-60.960500), 2)) ASC) AS Orden,
            IdCodigo, CodFijo, Nombre, Latitud, Longitud
        FROM dbo.CodigosFijos
        WHERE Estado = 2 AND Latitud IS NOT NULL AND Longitud IS NOT NULL
    )
    INSERT INTO dbo.DetalleAsignacion
        (IdAsignacion, OrdenSecuencia, IdCodigo, CodFijo, NombreTitular, DestinoLat, DestinoLon, EstadoOrden)
    SELECT @AsigCarlos, Orden, IdCodigo, CodFijo, Nombre, Latitud, Longitud, N'Pendiente'
    FROM TopCortes;

    -- Telemetria GPS 2026-10-18 para carlos.mendez (Corte)
    DELETE FROM dbo.SeguimientoGPS WHERE IdUsuario = @IdCarlos AND CAST(FechaHora AS DATE) = '2026-10-18';

    INSERT INTO dbo.SeguimientoGPS
        (IdUsuario, IdAsignacion, FechaHora, Latitud, Longitud, Velocidad, Rumbo, PrecisionGPS, EstadoOperativo, IdDetalleActual)
    SELECT
        @IdCarlos, @AsigCarlos,
        DATEADD(MINUTE, 0, '2026-10-18 08:15:00'),
        -16.375350, -60.960500, 0.0, 0.0, 4.0, N'Inicio de jornada Corte', NULL;

    INSERT INTO dbo.SeguimientoGPS
        (IdUsuario, IdAsignacion, FechaHora, Latitud, Longitud, Velocidad, Rumbo, PrecisionGPS, EstadoOperativo, IdDetalleActual)
    SELECT TOP 6
        @IdCarlos, @AsigCarlos,
        DATEADD(MINUTE, OrdenSecuencia * 6, '2026-10-18 08:15:00'),
        DestinoLat, DestinoLon, 0.0, 45.0, 4.0,
        N'Detenido en Corte ' + CAST(OrdenSecuencia AS NVARCHAR(10)),
        IdDetalle
    FROM dbo.DetalleAsignacion
    WHERE IdAsignacion = @AsigCarlos
    ORDER BY OrdenSecuencia ASC;
END;

-- 7. Sembrar asignacion limpia de 7 Reconexiones para sofia.vargas (Estado = 3 reales)
IF @IdSofia IS NOT NULL
BEGIN
    UPDATE d SET d.EstadoOrden = N'Reemplazada'
    FROM dbo.DetalleAsignacion d
    INNER JOIN dbo.Asignaciones a ON a.IdAsignacion = d.IdAsignacion
    WHERE a.IdUsuario = @IdSofia AND a.TipoActividad = N'Reconexion' AND d.EstadoOrden = N'Pendiente';

    UPDATE dbo.Asignaciones
    SET Estado = N'Reemplazada'
    WHERE IdUsuario = @IdSofia AND TipoActividad = N'Reconexion' AND Estado = N'Pendiente';

    INSERT INTO dbo.Asignaciones
        (IdUsuario, TipoActividad, FechaAsignacion, Estado, PuntoPartidaLat, PuntoPartidaLon, CantidadPuntos, DistanciaTotalM)
    VALUES
        (@IdSofia, N'Reconexion', '2026-10-18 09:00:00', N'Pendiente', -16.373800, -60.962500, 7, 2410.0);

    DECLARE @AsigSofia INT = SCOPE_IDENTITY();

    ;WITH TopRecon AS (
        SELECT TOP 7
            ROW_NUMBER() OVER (ORDER BY (POWER(Latitud - (-16.373800), 2) + POWER(Longitud - (-60.962500), 2)) ASC) AS Orden,
            IdCodigo, CodFijo, Nombre, Latitud, Longitud
        FROM dbo.CodigosFijos
        WHERE Estado = 3 AND Latitud IS NOT NULL AND Longitud IS NOT NULL
    )
    INSERT INTO dbo.DetalleAsignacion
        (IdAsignacion, OrdenSecuencia, IdCodigo, CodFijo, NombreTitular, DestinoLat, DestinoLon, EstadoOrden)
    SELECT @AsigSofia, Orden, IdCodigo, CodFijo, Nombre, Latitud, Longitud, N'Pendiente'
    FROM TopRecon;

    -- Telemetria GPS 2026-10-18 para sofia.vargas (Reconexion)
    DELETE FROM dbo.SeguimientoGPS WHERE IdUsuario = @IdSofia AND CAST(FechaHora AS DATE) = '2026-10-18';

    INSERT INTO dbo.SeguimientoGPS
        (IdUsuario, IdAsignacion, FechaHora, Latitud, Longitud, Velocidad, Rumbo, PrecisionGPS, EstadoOperativo, IdDetalleActual)
    SELECT
        @IdSofia, @AsigSofia,
        DATEADD(MINUTE, 0, '2026-10-18 09:10:00'),
        -16.373800, -60.962500, 0.0, 0.0, 4.0, N'Inicio de jornada Reconexión', NULL;

    INSERT INTO dbo.SeguimientoGPS
        (IdUsuario, IdAsignacion, FechaHora, Latitud, Longitud, Velocidad, Rumbo, PrecisionGPS, EstadoOperativo, IdDetalleActual)
    SELECT TOP 6
        @IdSofia, @AsigSofia,
        DATEADD(MINUTE, OrdenSecuencia * 6, '2026-10-18 09:10:00'),
        DestinoLat, DestinoLon, 0.0, 120.0, 4.0,
        N'Detenido en Reconexión ' + CAST(OrdenSecuencia AS NVARCHAR(10)),
        IdDetalle
    FROM dbo.DetalleAsignacion
    WHERE IdAsignacion = @AsigSofia
    ORDER BY OrdenSecuencia ASC;
END;
GO
