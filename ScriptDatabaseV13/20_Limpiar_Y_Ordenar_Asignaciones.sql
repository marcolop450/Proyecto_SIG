USE VisorDatosSIG;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

-- 1. Limpiar seguimiento referenciado e historial de asignaciones basura/reemplazadas
UPDATE dbo.SeguimientoGPS
   SET IdAsignacion = NULL,
       IdDetalleActual = NULL
 WHERE IdAsignacion IS NOT NULL OR IdDetalleActual IS NOT NULL;

DELETE FROM dbo.DetalleAsignacion;
DELETE FROM dbo.Asignaciones;

DBCC CHECKIDENT ('dbo.DetalleAsignacion', RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.Asignaciones', RESEED, 0) WITH NO_INFOMSGS;

-- Verificar IDs reales de usuarios tecnicos
DECLARE @IdPedro INT = ISNULL((SELECT TOP 1 IdUsuario FROM dbo.Usuarios WHERE Login = N'Pedro'), 3);
DECLARE @IdCarlos INT = ISNULL((SELECT TOP 1 IdUsuario FROM dbo.Usuarios WHERE Login = N'carlos.mendez'), 1004);
DECLARE @IdJuan INT = ISNULL((SELECT TOP 1 IdUsuario FROM dbo.Usuarios WHERE Login = N'Juan'), 2);
DECLARE @IdSofia INT = ISNULL((SELECT TOP 1 IdUsuario FROM dbo.Usuarios WHERE Login = N'sofia.vargas'), 1005);

-- Coordenadas de partida base (zona central San Ignacio)
DECLARE @BaseLat FLOAT = -16.37971016;
DECLARE @BaseLon FLOAT = -60.96092220;

-- Tabla temporal de candidatos Para Corte (Estado = 2) ordenados por cercania
DECLARE @ParaCorte TABLE (
    Rn INT IDENTITY(1,1),
    IdCodigo INT,
    CodFijo INT,
    Nombre NVARCHAR(150),
    Latitud FLOAT,
    Longitud FLOAT
);

INSERT INTO @ParaCorte (IdCodigo, CodFijo, Nombre, Latitud, Longitud)
SELECT TOP 30 IdCodigo, CodFijo, ISNULL(Nombre, N'TITULAR REGISTRADO'), Latitud, Longitud
FROM dbo.CodigosFijos
WHERE Estado = 2 AND Latitud IS NOT NULL AND Longitud IS NOT NULL
ORDER BY (POWER(Latitud - @BaseLat, 2) + POWER(Longitud - @BaseLon, 2)) ASC;

-- Tabla temporal de candidatos Cortado (Estado = 3)
DECLARE @Cortados TABLE (
    Rn INT IDENTITY(1,1),
    IdCodigo INT,
    CodFijo INT,
    Nombre NVARCHAR(150),
    Latitud FLOAT,
    Longitud FLOAT
);

INSERT INTO @Cortados (IdCodigo, CodFijo, Nombre, Latitud, Longitud)
SELECT TOP 35 IdCodigo, CodFijo, ISNULL(Nombre, N'TITULAR REGISTRADO'), Latitud, Longitud
FROM dbo.CodigosFijos
WHERE Estado = 3 AND Latitud IS NOT NULL AND Longitud IS NOT NULL
ORDER BY (POWER(Latitud - @BaseLat, 2) + POWER(Longitud - @BaseLon, 2)) ASC;

-- Tabla temporal de Normal (Estado = 1) para ordenes ya reconectadas en el lote En Curso
DECLARE @Normales TABLE (
    Rn INT IDENTITY(1,1),
    IdCodigo INT,
    CodFijo INT,
    Nombre NVARCHAR(150),
    Latitud FLOAT,
    Longitud FLOAT
);

INSERT INTO @Normales (IdCodigo, CodFijo, Nombre, Latitud, Longitud)
SELECT TOP 10 IdCodigo, CodFijo, ISNULL(Nombre, N'TITULAR REGISTRADO'), Latitud, Longitud
FROM dbo.CodigosFijos
WHERE Estado = 1 AND Latitud IS NOT NULL AND Longitud IS NOT NULL
ORDER BY (POWER(Latitud - @BaseLat, 2) + POWER(Longitud - @BaseLon, 2)) ASC;

-- #1: Pedro - Corte - Finalizado (4 puntos historicos ya cortados)
INSERT INTO dbo.Asignaciones (IdUsuario, TipoActividad, FechaAsignacion, Estado, PuntoPartidaLat, PuntoPartidaLon, CantidadPuntos, DistanciaTotalM, FechaInicio, FechaFin)
VALUES (@IdPedro, N'Corte', DATEADD(day, -2, SYSDATETIME()), N'Finalizado', @BaseLat, @BaseLon, 4, 1420.5, DATEADD(day, -2, DATEADD(hour, 1, SYSDATETIME())), DATEADD(day, -2, DATEADD(hour, 3, SYSDATETIME())));
DECLARE @Asig1 INT = SCOPE_IDENTITY();

INSERT INTO dbo.DetalleAsignacion (IdAsignacion, OrdenSecuencia, IdCodigo, CodFijo, NombreTitular, DestinoLat, DestinoLon, EstadoOrden, LecturaMedidor, Observacion, FechaEjecucion, EjecutadoLat, EjecutadoLon, PrecisionGPS)
SELECT @Asig1, Rn - 20, IdCodigo, CodFijo, Nombre, Latitud, Longitud, N'Cortado', 1100 + Rn, N'Corte ejecutado en medidor de fachada', DATEADD(day, -2, DATEADD(hour, 2, SYSDATETIME())), Latitud, Longitud, 4.0
FROM @Cortados WHERE Rn BETWEEN 21 AND 24;

-- #2: Pedro - Corte - En Curso (6 puntos: 2 ya cortados, 4 pendientes)
INSERT INTO dbo.Asignaciones (IdUsuario, TipoActividad, FechaAsignacion, Estado, PuntoPartidaLat, PuntoPartidaLon, CantidadPuntos, DistanciaTotalM, FechaInicio)
VALUES (@IdPedro, N'Corte', DATEADD(hour, -4, SYSDATETIME()), N'En Curso', @BaseLat, @BaseLon, 6, 1980.0, DATEADD(hour, -2, SYSDATETIME()));
DECLARE @Asig2 INT = SCOPE_IDENTITY();

INSERT INTO dbo.DetalleAsignacion (IdAsignacion, OrdenSecuencia, IdCodigo, CodFijo, NombreTitular, DestinoLat, DestinoLon, EstadoOrden, LecturaMedidor, Observacion, FechaEjecucion, EjecutadoLat, EjecutadoLon, PrecisionGPS)
SELECT @Asig2, Rn - 24, IdCodigo, CodFijo, Nombre, Latitud, Longitud, N'Cortado', 1220 + Rn, N'Corte ejecutado en ruta activa', DATEADD(hour, -1, SYSDATETIME()), Latitud, Longitud, 5.0
FROM @Cortados WHERE Rn BETWEEN 25 AND 26;

INSERT INTO dbo.DetalleAsignacion (IdAsignacion, OrdenSecuencia, IdCodigo, CodFijo, NombreTitular, DestinoLat, DestinoLon, EstadoOrden)
SELECT @Asig2, Rn + 2, IdCodigo, CodFijo, Nombre, Latitud, Longitud, N'Pendiente'
FROM @ParaCorte WHERE Rn BETWEEN 1 AND 4;

-- #3: Pedro - Corte - Pendiente (6 puntos nuevos sin iniciar)
INSERT INTO dbo.Asignaciones (IdUsuario, TipoActividad, FechaAsignacion, Estado, PuntoPartidaLat, PuntoPartidaLon, CantidadPuntos, DistanciaTotalM)
VALUES (@IdPedro, N'Corte', DATEADD(minute, -45, SYSDATETIME()), N'Pendiente', -16.3772, -60.9625, 6, 2140.0);
DECLARE @Asig3 INT = SCOPE_IDENTITY();

INSERT INTO dbo.DetalleAsignacion (IdAsignacion, OrdenSecuencia, IdCodigo, CodFijo, NombreTitular, DestinoLat, DestinoLon, EstadoOrden)
SELECT @Asig3, Rn - 4, IdCodigo, CodFijo, Nombre, Latitud, Longitud, N'Pendiente'
FROM @ParaCorte WHERE Rn BETWEEN 5 AND 10;

-- #4: carlos.mendez - Corte - Pendiente (6 puntos)
INSERT INTO dbo.Asignaciones (IdUsuario, TipoActividad, FechaAsignacion, Estado, PuntoPartidaLat, PuntoPartidaLon, CantidadPuntos, DistanciaTotalM)
VALUES (@IdCarlos, N'Corte', DATEADD(minute, -20, SYSDATETIME()), N'Pendiente', -16.37535, -60.96050, 6, 1890.0);
DECLARE @Asig4 INT = SCOPE_IDENTITY();

INSERT INTO dbo.DetalleAsignacion (IdAsignacion, OrdenSecuencia, IdCodigo, CodFijo, NombreTitular, DestinoLat, DestinoLon, EstadoOrden)
SELECT @Asig4, Rn - 10, IdCodigo, CodFijo, Nombre, Latitud, Longitud, N'Pendiente'
FROM @ParaCorte WHERE Rn BETWEEN 11 AND 16;

-- #5: Juan - Reconexion - En Curso (6 puntos: 2 ya reconectados, 4 pendientes)
INSERT INTO dbo.Asignaciones (IdUsuario, TipoActividad, FechaAsignacion, Estado, PuntoPartidaLat, PuntoPartidaLon, CantidadPuntos, DistanciaTotalM, FechaInicio)
VALUES (@IdJuan, N'Reconexion', DATEADD(hour, -3, SYSDATETIME()), N'En Curso', -16.37806, -60.96380, 6, 1750.0, DATEADD(hour, -1, SYSDATETIME()));
DECLARE @Asig5 INT = SCOPE_IDENTITY();

INSERT INTO dbo.DetalleAsignacion (IdAsignacion, OrdenSecuencia, IdCodigo, CodFijo, NombreTitular, DestinoLat, DestinoLon, EstadoOrden, LecturaMedidor, Observacion, FechaEjecucion, EjecutadoLat, EjecutadoLon, PrecisionGPS)
SELECT @Asig5, Rn, IdCodigo, CodFijo, Nombre, Latitud, Longitud, N'Reconectado', 1400 + Rn, N'Reconexion restablecida y verificada', DATEADD(minute, -40, SYSDATETIME()), Latitud, Longitud, 4.0
FROM @Normales WHERE Rn BETWEEN 1 AND 2;

INSERT INTO dbo.DetalleAsignacion (IdAsignacion, OrdenSecuencia, IdCodigo, CodFijo, NombreTitular, DestinoLat, DestinoLon, EstadoOrden)
SELECT @Asig5, Rn + 2, IdCodigo, CodFijo, Nombre, Latitud, Longitud, N'Pendiente'
FROM @Cortados WHERE Rn BETWEEN 1 AND 4;

-- #6: Juan - Reconexion - Pendiente (6 puntos nuevos)
INSERT INTO dbo.Asignaciones (IdUsuario, TipoActividad, FechaAsignacion, Estado, PuntoPartidaLat, PuntoPartidaLon, CantidadPuntos, DistanciaTotalM)
VALUES (@IdJuan, N'Reconexion', DATEADD(minute, -35, SYSDATETIME()), N'Pendiente', -16.37971, -60.96092, 6, 2050.0);
DECLARE @Asig6 INT = SCOPE_IDENTITY();

INSERT INTO dbo.DetalleAsignacion (IdAsignacion, OrdenSecuencia, IdCodigo, CodFijo, NombreTitular, DestinoLat, DestinoLon, EstadoOrden)
SELECT @Asig6, Rn - 4, IdCodigo, CodFijo, Nombre, Latitud, Longitud, N'Pendiente'
FROM @Cortados WHERE Rn BETWEEN 5 AND 10;

-- #7: sofia.vargas - Reconexion - Pendiente (6 puntos)
INSERT INTO dbo.Asignaciones (IdUsuario, TipoActividad, FechaAsignacion, Estado, PuntoPartidaLat, PuntoPartidaLon, CantidadPuntos, DistanciaTotalM)
VALUES (@IdSofia, N'Reconexion', DATEADD(minute, -15, SYSDATETIME()), N'Pendiente', -16.37380, -60.96250, 6, 1920.0);
DECLARE @Asig7 INT = SCOPE_IDENTITY();

INSERT INTO dbo.DetalleAsignacion (IdAsignacion, OrdenSecuencia, IdCodigo, CodFijo, NombreTitular, DestinoLat, DestinoLon, EstadoOrden)
SELECT @Asig7, Rn - 10, IdCodigo, CodFijo, Nombre, Latitud, Longitud, N'Pendiente'
FROM @Cortados WHERE Rn BETWEEN 11 AND 16;

COMMIT TRANSACTION;
GO
