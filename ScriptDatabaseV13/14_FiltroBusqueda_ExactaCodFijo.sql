-- ============================================================================
-- Script 14: Busqueda exacta prioritaria por CodFijo en sp_BuscarPrediosTotal
-- ============================================================================
USE VisorDatosSIG;
GO

CREATE OR ALTER PROCEDURE dbo.sp_BuscarPrediosTotal
    @Texto NVARCHAR(100) = NULL,
    @UV NVARCHAR(15) = NULL,
    @Mza NVARCHAR(10) = NULL,
    @Lote NVARCHAR(15) = NULL,
    @TipoSuministro NVARCHAR(30) = NULL,
    @Estado INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @TextoTrim NVARCHAR(100) = NULLIF(LTRIM(RTRIM(@Texto)), N'');
    DECLARE @ExactCodFijo INT = NULL;

    IF @TextoTrim IS NOT NULL AND @TextoTrim NOT LIKE N'%[^0-9]%'
    BEGIN
        SET @ExactCodFijo = TRY_CAST(@TextoTrim AS INT);
    END;

    WITH UniversoPredios AS (
        SELECT
            l.IdLote,
            COALESCE(l.NroLote, N'S/L') AS NroLote,
            COALESCE(m.UV, N'S/UV') AS UV,
            COALESCE(m.MZA, N'S/MZA') AS MZA,
            c.IdCodigo,
            c.CodFijo,
            COALESCE(c.Nombre, N'(Sin Suministro / Terreno Baldío)') AS Nombre,
            COALESCE(c.Estado, 0) AS Estado,
            c.FechaCambioEstado,
            COALESCE(c.Latitud, l.Latitud) AS Latitud,
            COALESCE(c.Longitud, l.Longitud) AS Longitud,
            CASE WHEN c.IdCodigo IS NOT NULL THEN 1 ELSE 0 END AS TieneSuministro
        FROM dbo.Lotes l
        LEFT JOIN dbo.CodigosFijos c ON c.IdLote = l.IdLote
        LEFT JOIN dbo.Manzanas m ON m.IdManzana = l.IdManzana

        UNION ALL

        SELECT
            NULL AS IdLote,
            COALESCE(N'L' + PARSENAME(c.CodF_SIG, 1), N'S/L') AS NroLote,
            COALESCE(N'UV ' + PARSENAME(c.CodF_SIG, 3), N'S/UV') AS UV,
            COALESCE(N'Mz. ' + PARSENAME(c.CodF_SIG, 2), N'S/MZA') AS MZA,
            c.IdCodigo,
            c.CodFijo,
            c.Nombre,
            c.Estado,
            c.FechaCambioEstado,
            c.Latitud,
            c.Longitud,
            1 AS TieneSuministro
        FROM dbo.CodigosFijos c
        WHERE c.IdLote IS NULL
    ),
    FiltradoBase AS (
        SELECT
            IdLote, NroLote, UV, MZA, IdCodigo, CodFijo, Nombre, Estado,
            FechaCambioEstado, Latitud, Longitud, TieneSuministro
        FROM UniversoPredios
        WHERE (@UV IS NULL OR UV = @UV OR UV LIKE N'%' + @UV + N'%')
          AND (@Mza IS NULL OR MZA = @Mza OR MZA LIKE N'%' + @Mza + N'%')
          AND (@Lote IS NULL OR NroLote = @Lote OR NroLote LIKE N'%' + @Lote + N'%')
          AND (
              @TipoSuministro IS NULL
              OR @TipoSuministro = N'TODOS'
              OR (@TipoSuministro = N'CON_SUMINISTRO' AND TieneSuministro = 1)
              OR (@TipoSuministro = N'SIN_SUMINISTRO' AND TieneSuministro = 0)
              OR (@TipoSuministro = N'PARA_CORTE' AND Estado = 2)
              OR (@TipoSuministro = N'CORTADO' AND Estado = 3)
              OR (@TipoSuministro = N'NORMAL' AND Estado = 1)
          )
          AND (@Estado IS NULL OR Estado = @Estado)
    ),
    HasExact AS (
        SELECT CASE
            WHEN @ExactCodFijo IS NOT NULL AND EXISTS (SELECT 1 FROM FiltradoBase WHERE CodFijo = @ExactCodFijo)
            THEN 1 ELSE 0 END AS Flag
    )
    SELECT
        f.IdLote,
        f.NroLote,
        f.UV,
        f.MZA,
        f.IdCodigo,
        f.CodFijo,
        f.Nombre,
        f.Estado,
        f.FechaCambioEstado,
        f.Latitud,
        f.Longitud,
        f.TieneSuministro,
        CASE f.Estado
            WHEN 0 THEN N'Sin Suministro'
            WHEN 1 THEN N'Normal'
            WHEN 2 THEN N'Para Corte'
            WHEN 3 THEN N'Cortado'
            WHEN 4 THEN N'Baja Parcial'
            WHEN 5 THEN N'Baja Total'
            ELSE N'Otro'
        END AS EstadoDesc
    FROM FiltradoBase f
    CROSS JOIN HasExact h
    WHERE (@TextoTrim IS NULL)
       OR (h.Flag = 1 AND f.CodFijo = @ExactCodFijo)
       OR (h.Flag = 0 AND (
               CONVERT(NVARCHAR(30), f.CodFijo) = @TextoTrim
            OR CONVERT(NVARCHAR(30), f.CodFijo) LIKE N'%' + @TextoTrim + N'%'
            OR f.NroLote LIKE N'%' + @TextoTrim + N'%'
            OR f.Nombre LIKE N'%' + @TextoTrim + N'%'
            OR f.UV LIKE N'%' + @TextoTrim + N'%'
            OR f.MZA LIKE N'%' + @TextoTrim + N'%'
       ))
    ORDER BY
        CASE WHEN f.CodFijo IS NOT NULL THEN 0 ELSE 1 END,
        f.CodFijo ASC,
        f.IdLote ASC;
END;
GO
