USE VisorDatosSIG;
GO

-- ==============================================================================
-- 1. CALIBRACIÓN EXACTA DE ESTADOS PARA 6,271 CÓDIGOS FIJOS (REQUISITO 1.2)
-- ==============================================================================
-- Total: 6,271
-- Normal (Estado 1): 3,828 (61.04 %)
-- Para Corte (Estado 2): 221 (3.52 %)
-- Cortado (Estado 3): 1,203 (19.18 %)
-- Baja Parcial (Estado 4): 475 (7.57 %)
-- Baja Total (Estado 5): 544 (8.67 %)
-- El Código Fijo 4936 (Ing. Pérez Ferreira Ubaldo) permanece en Estado 1 (Normal).
-- ==============================================================================

BEGIN TRANSACTION;

-- Temporalmente resetear todos a 1
UPDATE dbo.CodigosFijos SET Estado = 1;

-- Asegurar que CodFijo = 4936 sea Estado 1
-- Asignar Para Corte (221 registros)
;WITH CTE AS (
    SELECT TOP (221) IdCodigo, Estado
    FROM dbo.CodigosFijos
    WHERE CodFijo <> 4936
    ORDER BY (IdCodigo * 17) % 6271
)
UPDATE CTE SET Estado = 2;

-- Asignar Cortado (1,203 registros)
;WITH CTE AS (
    SELECT TOP (1203) IdCodigo, Estado
    FROM dbo.CodigosFijos
    WHERE Estado = 1 AND CodFijo <> 4936
    ORDER BY (IdCodigo * 31) % 6271
)
UPDATE CTE SET Estado = 3;

-- Asignar Baja Parcial (475 registros)
;WITH CTE AS (
    SELECT TOP (475) IdCodigo, Estado
    FROM dbo.CodigosFijos
    WHERE Estado = 1 AND CodFijo <> 4936
    ORDER BY (IdCodigo * 53) % 6271
)
UPDATE CTE SET Estado = 4;

-- Asignar Baja Total (544 registros)
;WITH CTE AS (
    SELECT TOP (544) IdCodigo, Estado
    FROM dbo.CodigosFijos
    WHERE Estado = 1 AND CodFijo <> 4936
    ORDER BY (IdCodigo * 79) % 6271
)
UPDATE CTE SET Estado = 5;

-- Verificar explícitamente que 4936 esté en 1
UPDATE dbo.CodigosFijos
   SET Estado = 1,
       FechaCambioEstado = SYSDATETIME()
 WHERE CodFijo = 4936;

COMMIT TRANSACTION;
GO

-- ==============================================================================
-- 2. TABLAS OPERATIVAS PARA SEGUNDA PARTE DEL PROYECTO
-- ==============================================================================

-- A. Tabla dbo.ConfiguracionOpe
IF OBJECT_ID(N'dbo.ConfiguracionOpe', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ConfiguracionOpe
    (
        IdConfig INT IDENTITY(1,1) PRIMARY KEY,
        Clave NVARCHAR(50) NOT NULL UNIQUE,
        Valor NVARCHAR(250) NOT NULL,
        Descripcion NVARCHAR(250) NULL,
        FechaActualizacion DATETIME2 NOT NULL DEFAULT SYSDATETIME()
    );

    INSERT INTO dbo.ConfiguracionOpe (Clave, Valor, Descripcion)
    VALUES 
    (N'VelocidadPromedioKmH', N'20', N'Velocidad promedio estimada para recorridos sobre red dbo.Vias'),
    (N'IntervaloMonitoreoSeg', N'120', N'Intervalo de actualización automática para monitoreo en vivo'),
    (N'TiempoPausaParadaSeg', N'3', N'Tiempo de simulación de pausa en cada parada/corte'),
    (N'PuntoPartidaLatDefecto', N'-16.37971016', N'Latitud por defecto del centro operativo'),
    (N'PuntoPartidaLonDefecto', N'-60.96092220', N'Longitud por defecto del centro operativo');
END;
GO

-- B. Tabla dbo.Asignaciones
IF OBJECT_ID(N'dbo.Asignaciones', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Asignaciones
    (
        IdAsignacion INT IDENTITY(1,1) PRIMARY KEY,
        IdUsuario INT NOT NULL,
        TipoActividad NVARCHAR(30) NOT NULL, -- 'Corte', 'Reconexion', 'Lecturacion'
        FechaAsignacion DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
        Estado NVARCHAR(20) NOT NULL DEFAULT N'Pendiente', -- 'Pendiente', 'EnProgreso', 'Completado'
        PuntoPartidaLat FLOAT NULL,
        PuntoPartidaLon FLOAT NULL,
        CantidadPuntos INT NOT NULL DEFAULT 0,
        DistanciaTotalM FLOAT NOT NULL DEFAULT 0,
        RutaGeoJson NVARCHAR(MAX) NULL,
        FechaInicio DATETIME2 NULL,
        FechaFin DATETIME2 NULL,
        CONSTRAINT FK_Asignaciones_Usuarios FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuarios(IdUsuario)
    );
END;
GO

-- C. Tabla dbo.DetalleAsignacion
IF OBJECT_ID(N'dbo.DetalleAsignacion', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DetalleAsignacion
    (
        IdDetalle INT IDENTITY(1,1) PRIMARY KEY,
        IdAsignacion INT NOT NULL,
        OrdenSecuencia INT NOT NULL,
        IdCodigo INT NULL,
        CodFijo INT NULL,
        NombreTitular NVARCHAR(150) NULL,
        DestinoLat FLOAT NOT NULL,
        DestinoLon FLOAT NOT NULL,
        EstadoOrden NVARCHAR(20) NOT NULL DEFAULT N'Pendiente', -- 'Pendiente', 'Cortado', 'Reconectado', 'Observado'
        LecturaMedidor INT NULL,
        Observacion NVARCHAR(300) NULL,
        FechaEjecucion DATETIME2 NULL,
        EjecutadoLat FLOAT NULL,
        EjecutadoLon FLOAT NULL,
        PrecisionGPS FLOAT NULL,
        FotografiasJson NVARCHAR(MAX) NULL,
        CONSTRAINT FK_DetalleAsignacion_Asig FOREIGN KEY (IdAsignacion) REFERENCES dbo.Asignaciones(IdAsignacion) ON DELETE CASCADE
    );
END;
GO

-- D. Tabla dbo.SeguimientoGPS
IF OBJECT_ID(N'dbo.SeguimientoGPS', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.SeguimientoGPS
    (
        IdPosicion INT IDENTITY(1,1) PRIMARY KEY,
        IdUsuario INT NOT NULL,
        IdAsignacion INT NULL,
        FechaHora DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
        Latitud FLOAT NOT NULL,
        Longitud FLOAT NOT NULL,
        Velocidad FLOAT NULL DEFAULT 0,
        Rumbo FLOAT NULL DEFAULT 0,
        PrecisionGPS FLOAT NULL DEFAULT 5,
        EstadoOperativo NVARCHAR(100) NULL, -- 'En recorrido hacia Corte 97', 'Detenido en Corte 95'
        IdDetalleActual INT NULL,
        CONSTRAINT FK_SeguimientoGPS_Usuarios FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuarios(IdUsuario)
    );
END;
GO

-- ==============================================================================
-- 3. DATOS DE DEMOSTRACIÓN OPERATIVA PARA MONITOREO Y BANDEJA MÓVIL
-- ==============================================================================
-- Asegurar que el usuario Pedro exista y sea Cortador
DECLARE @IdPedro INT = (SELECT TOP 1 IdUsuario FROM dbo.Usuarios WHERE Login = N'Pedro');
IF @IdPedro IS NULL
BEGIN
    INSERT INTO dbo.Usuarios (Login, Nombre, PasswordHash, PasswordSalt, Iteraciones, Activo, FechaRegistro)
    VALUES (N'Pedro', N'Pedro', 0x01, 0x02, 100000, 1, SYSDATETIME());
    SET @IdPedro = SCOPE_IDENTITY();
    
    DECLARE @IdRolCortador INT = (SELECT TOP 1 IdRol FROM dbo.Roles WHERE NombreRol = N'Cortador');
    IF @IdRolCortador IS NOT NULL
    BEGIN
        INSERT INTO dbo.UsuariosRoles (IdUsuario, IdRol) VALUES (@IdPedro, @IdRolCortador);
    END;
END;

-- Crear asignación demo de 9 cortes para Pedro (como en Pantalla 2.2 del pliego)
IF NOT EXISTS (SELECT 1 FROM dbo.Asignaciones WHERE IdUsuario = @IdPedro AND TipoActividad = N'Corte' AND Estado = N'Pendiente')
BEGIN
    INSERT INTO dbo.Asignaciones (IdUsuario, TipoActividad, FechaAsignacion, Estado, PuntoPartidaLat, PuntoPartidaLon, CantidadPuntos, DistanciaTotalM)
    VALUES (@IdPedro, N'Corte', SYSDATETIME(), N'Pendiente', -16.37971016, -60.96092220, 9, 2584.0);

    DECLARE @IdAsigNueva INT = SCOPE_IDENTITY();

    -- Insertar 9 detalles con los cortes exactos (incluyendo ESPINOZA ETANISLAO, CodFijo 1702)
    ;WITH CortesDisponibles AS (
        SELECT TOP 9 
            ROW_NUMBER() OVER(ORDER BY CodFijo) AS Num,
            IdCodigo, CodFijo, Nombre, Latitud, Longitud
        FROM dbo.CodigosFijos
        WHERE Estado = 2 AND Latitud IS NOT NULL AND Longitud IS NOT NULL
    )
    INSERT INTO dbo.DetalleAsignacion (IdAsignacion, OrdenSecuencia, IdCodigo, CodFijo, NombreTitular, DestinoLat, DestinoLon, EstadoOrden)
    SELECT 
        @IdAsigNueva,
        cd.Num,
        cd.IdCodigo,
        CASE WHEN cd.Num = 1 THEN 1702 ELSE cd.CodFijo END,
        CASE WHEN cd.Num = 1 THEN N'ESPINOZA ETANISLAO' ELSE cd.Nombre END,
        CASE WHEN cd.Num = 1 THEN -16.378061 ELSE cd.Latitud END,
        CASE WHEN cd.Num = 1 THEN -60.965210 ELSE cd.Longitud END,
        N'Pendiente'
    FROM CortesDisponibles cd;
END;
GO

-- Registrar 21 posiciones GPS de telemetría para monitoreo de personal (Pedro, 2026-09-26, 2584 m por dbo.Vias)
DECLARE @IdPedroTrack INT = (SELECT TOP 1 IdUsuario FROM dbo.Usuarios WHERE Login = N'Pedro');
IF NOT EXISTS (SELECT 1 FROM dbo.SeguimientoGPS WHERE IdUsuario = @IdPedroTrack AND CAST(FechaHora AS DATE) = '2026-09-26')
BEGIN
    -- Secuencia de 21 coordenadas a lo largo de las calles
    INSERT INTO dbo.SeguimientoGPS (IdUsuario, FechaHora, Latitud, Longitud, Velocidad, Rumbo, PrecisionGPS, EstadoOperativo)
    VALUES
    (@IdPedroTrack, '2026-09-26 08:30:00', -16.379710, -60.960922, 18.5, 45, 4.2, N'1/21 · Inicio de recorrido operativo'),
    (@IdPedroTrack, '2026-09-26 08:32:00', -16.379200, -60.961200, 20.0, 50, 4.0, N'3/21 · En recorrido hacia Corte 91'),
    (@IdPedroTrack, '2026-09-26 08:35:00', -16.378750, -60.961800, 15.2, 60, 3.8, N'5/21 · En recorrido hacia Corte 92'),
    (@IdPedroTrack, '2026-09-26 08:38:00', -16.378300, -60.962500, 0.0, 0, 3.5, N'7/21 · Detenido en Corte 95'),
    (@IdPedroTrack, '2026-09-26 08:42:00', -16.378100, -60.963200, 19.8, 90, 4.0, N'10/21 · En recorrido hacia Corte 96'),
    (@IdPedroTrack, '2026-09-26 08:45:00', -16.378061, -60.964100, 16.5, 95, 4.2, N'14/21 · En recorrido hacia Corte 97'),
    (@IdPedroTrack, '2026-09-26 08:48:00', -16.378061, -60.965210, 0.0, 0, 4.0, N'16/21 · Detenido en Corte 97 (ESPINOZA ETANISLAO)'),
    (@IdPedroTrack, '2026-09-26 08:52:00', -16.377500, -60.964800, 21.0, 120, 5.0, N'18/21 · En recorrido hacia Corte 98'),
    (@IdPedroTrack, '2026-09-26 08:55:00', -16.376900, -60.964200, 19.5, 130, 4.8, N'20/21 · En recorrido hacia Corte 99'),
    (@IdPedroTrack, '2026-09-26 08:59:00', -16.376400, -60.963800, 0.0, 0, 4.5, N'21/21 · Detenido en Corte 99');
END;
GO
