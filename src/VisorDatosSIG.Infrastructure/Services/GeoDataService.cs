using System.Text;
using System.Text.Json;
using Dapper;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using NetTopologySuite.IO;
using VisorDatosSIG.Application.DTOs;
using VisorDatosSIG.Application.Interfaces;

namespace VisorDatosSIG.Infrastructure.Services;

public class GeoDataService : IGeoDataService
{
    private readonly string _connectionString;
    private readonly WKTReader _wktReader = new();
    private readonly GeoJsonWriter _geoJsonWriter = new();

    public GeoDataService(IConfiguration configuration)
    {
        _connectionString = configuration.GetConnectionString("DefaultConnection") 
            ?? "Server=localhost;Database=VisorDatosSIG;Integrated Security=True;TrustServerCertificate=True;";
    }

    public async Task<EstadisticasCapasDto> ObtenerEstadisticasAsync()
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        const string sql = @"
            SELECT 
                (SELECT COUNT(*) FROM dbo.Manzanas WHERE Geom IS NOT NULL) AS TotalManzanas,
                (SELECT COUNT(*) FROM dbo.Lotes WHERE Geom IS NOT NULL) AS TotalLotes,
                (SELECT COUNT(*) FROM dbo.CodigosFijos WHERE Geom IS NOT NULL) AS TotalCodigosFijos,
                (SELECT COUNT(*) FROM dbo.Vias WHERE Geom IS NOT NULL) AS TotalVias;";

        return await conn.QuerySingleAsync<EstadisticasCapasDto>(sql);
    }

    public async Task<string> ObtenerManzanasGeoJsonAsync(string? bbox = null)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        const string sql = @"
            SELECT IdManzana, UV_MZA, UV, MZA, Geom.STAsText() AS Wkt
            FROM dbo.Manzanas
            WHERE Geom IS NOT NULL;";

        var rows = await conn.QueryAsync<dynamic>(sql);
        return ConstruirFeatureCollection(rows, (r, props) => {
            props["id"] = (int)r.IdManzana;
            props["uv_mza"] = (string?)r.UV_MZA;
            props["uv"] = (string?)r.UV;
            props["mza"] = (string?)r.MZA;
        });
    }

    public async Task<string> ObtenerLotesGeoJsonAsync(string? bbox = null, int limit = 5000)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        string sql = @$"
            SELECT TOP ({limit}) l.IdLote, l.NroLote, l.IdManzana, m.UV, m.MZA, l.Geom.STAsText() AS Wkt
            FROM dbo.Lotes l
            LEFT JOIN dbo.Manzanas m ON m.IdManzana = l.IdManzana
            WHERE l.Geom IS NOT NULL;";

        var rows = await conn.QueryAsync<dynamic>(sql);
        return ConstruirFeatureCollection(rows, (r, props) => {
            props["id"] = (int)r.IdLote;
            props["nroLote"] = (string?)r.NroLote;
            props["idManzana"] = (int?)r.IdManzana;
            props["uv"] = (string?)r.UV;
            props["mza"] = (string?)r.MZA;
        });
    }

    public async Task<string> ObtenerViasGeoJsonAsync(string? bbox = null)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        const string sql = @"
            SELECT IdVia, OBJECTID, Nombre, TipoVia, OSMID, Geom.STAsText() AS Wkt
            FROM dbo.Vias
            WHERE Geom IS NOT NULL;";

        var rows = await conn.QueryAsync<dynamic>(sql);
        return ConstruirFeatureCollection(rows, (r, props) => {
            props["id"] = (int)r.IdVia;
            props["objectid"] = (int?)r.OBJECTID;
            props["nombre"] = (string?)r.Nombre;
            props["tipoVia"] = (string?)r.TipoVia;
            props["osmid"] = (string?)r.OSMID;
        });
    }

    public async Task<string> ObtenerCodigosFijosGeoJsonAsync(string? bbox = null, int limit = 6500)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        string sql = @$"
            SELECT TOP ({limit}) 
                c.IdCodigo, c.CodFijo, c.CodF_SIG, c.Nombre, c.Estado, c.FechaCambioEstado,
                c.Longitud, c.Latitud, c.IdLote, l.NroLote, m.UV, m.MZA,
                c.Geom.STAsText() AS Wkt
            FROM dbo.CodigosFijos c
            LEFT JOIN dbo.Lotes l ON l.IdLote = c.IdLote
            LEFT JOIN dbo.Manzanas m ON m.IdManzana = l.IdManzana
            WHERE c.Geom IS NOT NULL;";

        var rows = await conn.QueryAsync<dynamic>(sql);
        return ConstruirFeatureCollection(rows, (r, props) => {
            props["id"] = (int)r.IdCodigo;
            props["codFijo"] = (int?)r.CodFijo;
            props["nombre"] = (string?)r.Nombre;
            props["estado"] = (byte)r.Estado;
            props["fechaCambioEstado"] = ((DateTime)r.FechaCambioEstado).ToString("yyyy-MM-dd");
            props["estadoDesc"] = ((byte)r.Estado) switch {
                1 => "Normal",
                2 => "Para Corte",
                3 => "Cortado",
                4 => "Baja Parcial",
                5 => "Baja Total",
                _ => "Otro"
            };

            string? codSig = (string?)r.CodF_SIG;
            string? uv = (string?)r.UV;
            string? mza = (string?)r.MZA;
            string? nroLote = (string?)r.NroLote;
            if (string.IsNullOrWhiteSpace(uv) && !string.IsNullOrWhiteSpace(codSig))
            {
                var parts = codSig.Split('.');
                if (parts.Length == 3)
                {
                    uv = "UV " + parts[0];
                    mza = "Mz. " + parts[1];
                    nroLote = "L" + parts[2];
                }
            }
            props["nroLote"] = nroLote;
            props["uv"] = uv;
            props["mza"] = mza;
            props["codSIG"] = codSig ?? (uv != null && mza != null && nroLote != null ? $"{uv}.{mza}.{nroLote}" : "-");
            props["latitud"] = (double?)r.Latitud;
            props["longitud"] = (double?)r.Longitud;
        });
    }

    public async Task<IEnumerable<InmuebleSearchResultDto>> BuscarInmueblesAsync(string? texto, string? uv, string? mza, string? lote, string? tipoPredio = "TODOS")
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        var p = new DynamicParameters();
        p.Add("@Texto", string.IsNullOrWhiteSpace(texto) ? null : texto.Trim());
        p.Add("@UV", string.IsNullOrWhiteSpace(uv) ? null : uv.Trim());
        p.Add("@Mza", string.IsNullOrWhiteSpace(mza) ? null : mza.Trim());
        p.Add("@Lote", string.IsNullOrWhiteSpace(lote) ? null : lote.Trim());
        p.Add("@TipoSuministro", string.IsNullOrWhiteSpace(tipoPredio) ? "TODOS" : tipoPredio.Trim().ToUpperInvariant());

        return await conn.QueryAsync<InmuebleSearchResultDto>(
            "dbo.sp_BuscarPrediosTotal",
            p,
            commandType: System.Data.CommandType.StoredProcedure
        );
    }

    public async Task<FiltrosDisponiblesDto> ObtenerFiltrosDisponiblesAsync(string? uv = null)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        string? uvNormal = string.IsNullOrWhiteSpace(uv) ? null : uv.Trim();

        const string sqlUV = @"
            SELECT DISTINCT CleanUV AS UV FROM (
                SELECT NULLIF(LTRIM(RTRIM(REPLACE(REPLACE(m.UV, CHAR(13), ''), CHAR(10), ''))), '') AS CleanUV
                FROM dbo.Manzanas m
                UNION
                SELECT N'UV ' + PARSENAME(c.CodF_SIG, 3) AS CleanUV
                FROM dbo.CodigosFijos c
                WHERE c.IdLote IS NULL AND c.CodF_SIG IS NOT NULL AND PARSENAME(c.CodF_SIG, 3) IS NOT NULL
            ) t
            WHERE CleanUV IS NOT NULL
            ORDER BY CleanUV;";

        const string sqlMZA = @"
            SELECT DISTINCT CleanMZA AS MZA FROM (
                SELECT NULLIF(LTRIM(RTRIM(REPLACE(REPLACE(m.MZA, CHAR(13), ''), CHAR(10), ''))), '') AS CleanMZA
                FROM dbo.Manzanas m
                WHERE @UV IS NULL OR m.UV = @UV OR m.UV LIKE '%' + @UV + '%'
                UNION
                SELECT N'Mz. ' + PARSENAME(c.CodF_SIG, 2) AS CleanMZA
                FROM dbo.CodigosFijos c
                WHERE c.IdLote IS NULL AND c.CodF_SIG IS NOT NULL AND PARSENAME(c.CodF_SIG, 2) IS NOT NULL
                  AND (@UV IS NULL OR (N'UV ' + PARSENAME(c.CodF_SIG, 3)) = @UV OR (N'UV ' + PARSENAME(c.CodF_SIG, 3)) LIKE '%' + @UV + '%')
            ) t
            WHERE CleanMZA IS NOT NULL
            ORDER BY CleanMZA;";

        const string sqlLotes = @"
            SELECT DISTINCT TOP 200 NULLIF(LTRIM(RTRIM(REPLACE(REPLACE(l.NroLote, CHAR(13), ''), CHAR(10), ''))), '') AS NroLote 
            FROM dbo.Lotes l
            WHERE NULLIF(LTRIM(RTRIM(REPLACE(REPLACE(l.NroLote, CHAR(13), ''), CHAR(10), ''))), '') IS NOT NULL
            ORDER BY NroLote;";

        var uvs = (await conn.QueryAsync<string>(sqlUV)).ToList();
        var mzas = (await conn.QueryAsync<string>(sqlMZA, new { UV = uvNormal })).ToList();
        var lotes = (await conn.QueryAsync<string>(sqlLotes)).ToList();

        return new FiltrosDisponiblesDto
        {
            ListaUV = uvs,
            ListaMZA = mzas,
            ListaLotes = lotes
        };
    }

    public async Task<object?> ObtenerDetalleEntidadAsync(string capa, int id)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        string capaNormal = capa.Trim().ToLowerInvariant();
        switch (capaNormal)
        {
            case "manzanas":
                return await conn.QuerySingleOrDefaultAsync(
                    "SELECT IdManzana, UV_MZA, UV, MZA, Geom.STAsText() AS Wkt FROM dbo.Manzanas WHERE IdManzana = @Id", new { Id = id });

            case "lotes":
                return await conn.QuerySingleOrDefaultAsync(@"
                    SELECT l.IdLote, l.NroLote, l.IdManzana, m.UV, m.MZA, l.Geom.STAsText() AS Wkt
                    FROM dbo.Lotes l
                    LEFT JOIN dbo.Manzanas m ON m.IdManzana = l.IdManzana
                    WHERE l.IdLote = @Id", new { Id = id });

            case "codigosfijos":
                return await conn.QuerySingleOrDefaultAsync(@"
                    SELECT c.IdCodigo, c.CodF_SQL, c.CodF_SIG, c.CodFijo, c.Nombre, c.Estado, c.FechaCambioEstado,
                           c.Longitud, c.Latitud, l.NroLote, m.UV, m.MZA, c.Geom.STAsText() AS Wkt
                    FROM dbo.CodigosFijos c
                    LEFT JOIN dbo.Lotes l ON l.IdLote = c.IdLote
                    LEFT JOIN dbo.Manzanas m ON m.IdManzana = l.IdManzana
                    WHERE c.IdCodigo = @Id", new { Id = id });

            case "vias":
                return await conn.QuerySingleOrDefaultAsync(
                    "SELECT IdVia, OBJECTID, Nombre, TipoVia, OSMID, Geom.STAsText() AS Wkt FROM dbo.Vias WHERE IdVia = @Id", new { Id = id });

            default:
                return null;
        }
    }

    private string ConstruirFeatureCollection(IEnumerable<dynamic> rows, Action<dynamic, Dictionary<string, object?>> fillProps)
    {
        var sb = new StringBuilder();
        sb.Append("{\"type\":\"FeatureCollection\",\"features\":[");
        bool first = true;

        foreach (var r in rows)
        {
            string? wkt = (string?)r.Wkt;
            if (string.IsNullOrWhiteSpace(wkt)) continue;

            try
            {
                var geom = _wktReader.Read(wkt);
                string geomJson = _geoJsonWriter.Write(geom);

                var props = new Dictionary<string, object?>();
                fillProps(r, props);
                string propsJson = JsonSerializer.Serialize(props);

                if (!first) sb.Append(',');
                first = false;

                sb.Append("{\"type\":\"Feature\",\"geometry\":");
                sb.Append(geomJson);
                sb.Append(",\"properties\":");
                sb.Append(propsJson);
                sb.Append('}');
            }
            catch
            {
                // Ignorar geometrías corruptas para no cortar la colección
            }
        }

        sb.Append("]}");
        return sb.ToString();
    }

    public async Task<bool> CambiarEstadoSuministroAsync(int codFijo, byte nuevoEstado, string usuario, string? motivo)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        var p = new DynamicParameters();
        p.Add("@CodFijo", codFijo);
        p.Add("@NuevoEstado", nuevoEstado);
        p.Add("@Usuario", usuario);
        p.Add("@Motivo", motivo);

        var res = await conn.QueryFirstOrDefaultAsync<dynamic>(
            "dbo.sp_CambiarEstadoSuministro",
            p,
            commandType: System.Data.CommandType.StoredProcedure
        );

        if (res != null)
        {
            // Propagar coherencia a las órdenes pendientes si el suministro salió de su cola operativa
            if (nuevoEstado != 2)
            {
                string estadoCierre = nuevoEstado == 3 ? "Cortado" : "Observado";
                await conn.ExecuteAsync(
                    @"UPDATE d
                         SET d.EstadoOrden = @EstadoCierre,
                             d.Observacion = COALESCE(NULLIF(d.Observacion, N''), @Obs),
                             d.FechaEjecucion = ISNULL(d.FechaEjecucion, SYSDATETIME())
                      FROM dbo.DetalleAsignacion d
                      INNER JOIN dbo.Asignaciones a ON a.IdAsignacion = d.IdAsignacion
                      WHERE d.CodFijo = @CodFijo
                        AND d.EstadoOrden = N'Pendiente'
                        AND a.TipoActividad = N'Corte'
                        AND a.Estado IN (N'Pendiente', N'En Curso');",
                    new
                    {
                        EstadoCierre = estadoCierre,
                        Obs = $"Actualizado manualmente a estado {nuevoEstado} por {usuario}",
                        CodFijo = codFijo
                    });
            }

            if (nuevoEstado != 3)
            {
                string estadoCierre = nuevoEstado == 1 ? "Reconectado" : "Observado";
                await conn.ExecuteAsync(
                    @"UPDATE d
                         SET d.EstadoOrden = @EstadoCierre,
                             d.Observacion = COALESCE(NULLIF(d.Observacion, N''), @Obs),
                             d.FechaEjecucion = ISNULL(d.FechaEjecucion, SYSDATETIME())
                      FROM dbo.DetalleAsignacion d
                      INNER JOIN dbo.Asignaciones a ON a.IdAsignacion = d.IdAsignacion
                      WHERE d.CodFijo = @CodFijo
                        AND d.EstadoOrden = N'Pendiente'
                        AND a.TipoActividad = N'Reconexion'
                        AND a.Estado IN (N'Pendiente', N'En Curso');",
                    new
                    {
                        EstadoCierre = estadoCierre,
                        Obs = $"Actualizado manualmente a estado {nuevoEstado} por {usuario}",
                        CodFijo = codFijo
                    });
            }

            await conn.ExecuteAsync(
                @"UPDATE a
                     SET a.Estado = N'Finalizado',
                         a.FechaInicio = ISNULL(a.FechaInicio, SYSDATETIME()),
                         a.FechaFin = ISNULL(a.FechaFin, SYSDATETIME())
                  FROM dbo.Asignaciones a
                  WHERE a.Estado IN (N'Pendiente', N'En Curso')
                    AND NOT EXISTS (
                        SELECT 1 FROM dbo.DetalleAsignacion d
                        WHERE d.IdAsignacion = a.IdAsignacion
                          AND d.EstadoOrden = N'Pendiente'
                    );");
        }

        return res != null;
    }
}
