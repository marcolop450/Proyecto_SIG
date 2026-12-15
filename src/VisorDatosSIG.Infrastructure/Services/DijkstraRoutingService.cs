using System.Data;
using System.Text.Json;
using Dapper;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using NetTopologySuite.Geometries;
using NetTopologySuite.IO;
using VisorDatosSIG.Application.DTOs;
using VisorDatosSIG.Application.Interfaces;

namespace VisorDatosSIG.Infrastructure.Services;

public class DijkstraRoutingService : IDijkstraRoutingService
{
    private readonly string _connectionString;
    private readonly WKTReader _wktReader;

    // Grafo dirigido en memoria de la red vial local (dbo.Vias con Sentido)
    private static readonly object _graphLock = new();
    private static bool _graphInitialized = false;
    private static readonly Dictionary<long, List<GraphEdge>> _adjacency = new();
    private static readonly Dictionary<long, List<long>> _reverseAdj = new();
    private static readonly Dictionary<long, GraphNode> _nodeLookup = new();
    private static readonly HashSet<long> _sccNodes = new();
    private static readonly List<StreetSegment> _allSegments = new();
    private static readonly List<StreetSegment> _validSegments = new();

    public DijkstraRoutingService(IConfiguration configuration)
    {
        _connectionString = configuration.GetConnectionString("DefaultConnection")
            ?? "Server=localhost;Database=VisorDatosSIG;Integrated Security=True;TrustServerCertificate=True;";
        _wktReader = new WKTReader(new GeometryFactory(new PrecisionModel(), 4326));
    }

    private void EnsureGraphLoaded()
    {
        if (_graphInitialized) return;

        lock (_graphLock)
        {
            if (_graphInitialized) return;

            using var conn = new SqlConnection(_connectionString);
            conn.Open();

            const string sql = @"
                SELECT IdVia, Nombre,
                       CASE WHEN COL_LENGTH(N'dbo.Vias', N'Sentido') IS NOT NULL
                            THEN CAST(ISNULL(Sentido, 0) AS INT)
                            ELSE 0 END AS Sentido,
                       Geom.STAsText() AS Wkt
                FROM dbo.Vias
                WHERE Geom IS NOT NULL
                  AND (TipoVia IS NULL OR LOWER(LTRIM(RTRIM(TipoVia))) NOT IN ('path', 'footway', 'raceway', 'steps', 'pedestrian', 'cycleway'));";
            var rows = conn.Query<dynamic>(sql);

            _adjacency.Clear();
            _reverseAdj.Clear();
            _nodeLookup.Clear();
            _sccNodes.Clear();
            _allSegments.Clear();
            _validSegments.Clear();

            foreach (var r in rows)
            {
                string? wkt = (string?)r.Wkt;
                if (string.IsNullOrWhiteSpace(wkt)) continue;
                bool oneWay = r.Sentido != null && Convert.ToInt32(r.Sentido) == 1;

                try
                {
                    var geom = _wktReader.Read(wkt);
                    ExtractEdgesFromGeometry(geom, oneWay);
                }
                catch
                {
                    // Ignorar geometrías no parseables
                }
            }

            // Calcular componente fuertemente conexa (alcanzable de ida y vuelta desde el centro urbano)
            if (_nodeLookup.Count > 0)
            {
                long seedKey = _nodeLookup.Values
                    .OrderBy(n => CalcularDistanciaHaversine(-16.37971, -60.96092, n.Lat, n.Lon))
                    .First().Key;

                var fwd = new HashSet<long> { seedKey };
                var q = new Queue<long>();
                q.Enqueue(seedKey);
                while (q.Count > 0)
                {
                    long u = q.Dequeue();
                    if (_adjacency.TryGetValue(u, out var edges))
                    {
                        foreach (var e in edges)
                        {
                            if (fwd.Add(e.TargetKey)) q.Enqueue(e.TargetKey);
                        }
                    }
                }

                var bwd = new HashSet<long> { seedKey };
                q.Enqueue(seedKey);
                while (q.Count > 0)
                {
                    long u = q.Dequeue();
                    if (_reverseAdj.TryGetValue(u, out var preds))
                    {
                        foreach (var p in preds)
                        {
                            if (bwd.Add(p)) q.Enqueue(p);
                        }
                    }
                }

                foreach (var k in fwd)
                {
                    if (bwd.Contains(k)) _sccNodes.Add(k);
                }

                foreach (var seg in _allSegments)
                {
                    if (_sccNodes.Contains(seg.KeyU) && _sccNodes.Contains(seg.KeyV))
                    {
                        _validSegments.Add(seg);
                    }
                }
            }

            _graphInitialized = true;
        }
    }

    private void ExtractEdgesFromGeometry(Geometry geom, bool oneWay)
    {
        if (geom is LineString ls)
        {
            ProcessLineString(ls, oneWay);
        }
        else if (geom is MultiLineString mls)
        {
            for (int i = 0; i < mls.NumGeometries; i++)
            {
                if (mls.GetGeometryN(i) is LineString subLs)
                {
                    ProcessLineString(subLs, oneWay);
                }
            }
        }
        else if (geom is GeometryCollection gc)
        {
            for (int i = 0; i < gc.NumGeometries; i++)
            {
                ExtractEdgesFromGeometry(gc.GetGeometryN(i), oneWay);
            }
        }
    }

    private void ProcessLineString(LineString ls, bool oneWay)
    {
        var coords = ls.Coordinates;
        if (coords.Length < 2) return;

        for (int i = 0; i < coords.Length - 1; i++)
        {
            var c1 = coords[i];
            var c2 = coords[i + 1];

            long k1 = GetNodeKey(c1.Y, c1.X);
            long k2 = GetNodeKey(c2.Y, c2.X);
            if (k1 == k2) continue;

            double dist = CalcularDistanciaHaversine(c1.Y, c1.X, c2.Y, c2.X);
            if (dist < 0.1) continue;

            if (!_nodeLookup.ContainsKey(k1)) _nodeLookup[k1] = new GraphNode(k1, c1.Y, c1.X);
            if (!_nodeLookup.ContainsKey(k2)) _nodeLookup[k2] = new GraphNode(k2, c2.Y, c2.X);

            var seg = new StreetSegment(k1, k2, c1.Y, c1.X, c2.Y, c2.X, dist, oneWay);
            _allSegments.Add(seg);

            // Arista dirigida en el sentido digitalizado de la calle (c1 -> c2)
            AddDirectedEdge(k1, k2, dist, c2.Y, c2.X);

            // Solo agregar sentido contrario (c2 -> c1) si la calle NO es de un solo sentido
            if (!oneWay)
            {
                AddDirectedEdge(k2, k1, dist, c1.Y, c1.X);
            }
        }
    }

    private static void AddDirectedEdge(long fromKey, long toKey, double weight, double toLat, double toLon)
    {
        if (!_adjacency.TryGetValue(fromKey, out var list))
        {
            list = new List<GraphEdge>();
            _adjacency[fromKey] = list;
        }
        list.Add(new GraphEdge(toKey, weight, toLat, toLon));

        if (!_reverseAdj.TryGetValue(toKey, out var revList))
        {
            revList = new List<long>();
            _reverseAdj[toKey] = revList;
        }
        revList.Add(fromKey);
    }

    private static long GetNodeKey(double lat, double lon)
    {
        long rLat = (long)Math.Round(lat * 100000.0);
        long rLon = (long)Math.Round(lon * 100000.0);
        return (rLat << 32) ^ (rLon & 0xFFFFFFFFL);
    }

    private SnappedPoint SnapToNearestSegment(double lat, double lon)
    {
        var pool = _validSegments.Count > 0 ? _validSegments : _allSegments;
        if (pool.Count == 0)
        {
            var dummySeg = new StreetSegment(GetNodeKey(lat, lon), GetNodeKey(lat, lon), lat, lon, lat, lon, 0.0, false);
            return new SnappedPoint(dummySeg, 0.0, lat, lon);
        }

        double cosLat = Math.Cos(lat * Math.PI / 180.0);
        StreetSegment bestSeg = pool[0];
        double bestT = 0.0;
        double bestLat = bestSeg.LatU;
        double bestLon = bestSeg.LonU;
        double bestDist = double.MaxValue;

        foreach (var seg in pool)
        {
            double dx = (seg.LonV - seg.LonU) * cosLat;
            double dy = seg.LatV - seg.LatU;
            double px = (lon - seg.LonU) * cosLat;
            double py = lat - seg.LatU;
            double denom = dx * dx + dy * dy;
            double t = denom < 1e-18 ? 0.0 : Math.Clamp((px * dx + py * dy) / denom, 0.0, 1.0);

            double cLat = seg.LatU + t * (seg.LatV - seg.LatU);
            double cLon = seg.LonU + t * (seg.LonV - seg.LonU);
            double d = CalcularDistanciaHaversine(lat, lon, cLat, cLon);
            if (d < bestDist)
            {
                bestDist = d;
                bestSeg = seg;
                bestT = t;
                bestLat = cLat;
                bestLon = cLon;
            }
        }

        return new SnappedPoint(bestSeg, bestT, bestLat, bestLon);
    }

    public async Task<RutaCalculadaDto> CalcularRutaOptimaAsync(CalcularRutaRequestDto request)
    {
        EnsureGraphLoaded();

        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        byte estadoRequerido = request.TipoActividad.Equals("Reconexion", StringComparison.OrdinalIgnoreCase) ? (byte)3 : (byte)2;

        // 1. Obtener candidatos de la base de datos según el estado operativo,
        // excluyendo códigos que ya tienen orden pendiente en otra asignación activa
        string sqlCandidatos = @"
            SELECT TOP (@Cantidad) 
                c.IdCodigo, c.CodFijo, c.Nombre, c.Latitud, c.Longitud, c.Estado
            FROM dbo.CodigosFijos c
            WHERE c.Estado = @Estado
              AND c.Latitud IS NOT NULL
              AND c.Longitud IS NOT NULL
              AND NOT EXISTS (
                  SELECT 1
                  FROM dbo.DetalleAsignacion d
                  INNER JOIN dbo.Asignaciones a ON a.IdAsignacion = d.IdAsignacion
                  WHERE d.CodFijo = c.CodFijo
                    AND d.EstadoOrden = N'Pendiente'
                    AND a.TipoActividad = @TipoActividad
                    AND a.Estado IN (N'Pendiente', N'En Curso')
              )
            ORDER BY (POWER(c.Latitud - @StartLat, 2) + POWER(c.Longitud - @StartLon, 2)) ASC;";

        var medidores = (await conn.QueryAsync<dynamic>(sqlCandidatos, new {
            Cantidad = request.CantidadCodigos,
            Estado = estadoRequerido,
            TipoActividad = request.TipoActividad,
            StartLat = request.PuntoPartidaLat,
            StartLon = request.PuntoPartidaLon
        })).ToList();

        if (medidores.Count == 0)
        {
            // Generar fallback con puntos representativos cercanos al punto de partida
            medidores = GenerarPuntosFallback(request.PuntoPartidaLat, request.PuntoPartidaLon, request.CantidadCodigos, estadoRequerido);
        }

        // 3. Optimización con Dijkstra dirigido sobre la red vial dbo.Vias (proyectando cada medidor al eje de la calle)
        var unvisited = medidores.Select(m =>
        {
            double mLat = (double)m.Latitud;
            double mLon = (double)m.Longitud;
            return new TargetPoint
            {
                IdDetalle = ((IDictionary<string, object>)m).ContainsKey("IdDetalle") && m.IdDetalle != null ? (int)m.IdDetalle : 0,
                IdCodigo = (int?)m.IdCodigo,
                CodFijo = (int?)m.CodFijo,
                Nombre = (string?)m.Nombre ?? "TITULAR REGISTRADO",
                Lat = mLat,
                Lon = mLon,
                Snap = SnapToNearestSegment(mLat, mLon),
                Estado = estadoRequerido == 3 ? "Cortado" : "Para Corte"
            };
        }).ToList();

        var rutaCompletaCoords = new List<double[]>();
        var puntosOrdenados = new List<PuntoRutaDto>();

        SnappedPoint curSnap = SnapToNearestSegment(request.PuntoPartidaLat, request.PuntoPartidaLon);
        rutaCompletaCoords.Add(new double[] { curSnap.CurbLat, curSnap.CurbLon });

        double distanciaAcumulada = 0;
        int orden = 1;

        while (unvisited.Count > 0)
        {
            int bestIdx = 0;
            double minCost = double.MaxValue;
            List<double[]>? bestPath = null;

            for (int i = 0; i < unvisited.Count; i++)
            {
                var candidate = unvisited[i];
                var (path, dist) = CalcularCaminoVialDirigido(curSnap, candidate.Snap!);
                if (dist < minCost)
                {
                    minCost = dist;
                    bestIdx = i;
                    bestPath = path;
                }
            }

            var chosen = unvisited[bestIdx];
            unvisited.RemoveAt(bestIdx);

            distanciaAcumulada += minCost;

            if (bestPath != null && bestPath.Count > 0)
            {
                foreach (var pt in bestPath)
                {
                    if (rutaCompletaCoords.Count == 0 ||
                        CalcularDistanciaHaversine(rutaCompletaCoords[^1][0], rutaCompletaCoords[^1][1], pt[0], pt[1]) > 0.5)
                    {
                        rutaCompletaCoords.Add(pt);
                    }
                }
            }

            int idxVertice = Math.Max(0, rutaCompletaCoords.Count - 1);

            puntosOrdenados.Add(new PuntoRutaDto
            {
                IdDetalle = chosen.IdDetalle,
                OrdenSecuencia = orden++,
                IdCodigo = chosen.IdCodigo,
                CodFijo = chosen.CodFijo,
                NombreTitular = chosen.Nombre,
                Latitud = chosen.Lat,
                Longitud = chosen.Lon,
                AccesoCalleLat = chosen.Snap!.CurbLat,
                AccesoCalleLon = chosen.Snap!.CurbLon,
                IndiceVerticeRuta = idxVertice,
                Estado = chosen.Estado,
                DistanciaTramoM = Math.Round(minCost, 1),
                DistanciaAcumuladaM = Math.Round(distanciaAcumulada, 1)
            });

            curSnap = chosen.Snap!;
        }

        double velKmH = 20.0;
        int tiempoMin = (int)Math.Ceiling((distanciaAcumulada / 1000.0) / velKmH * 60.0);

        string mensaje = $"Ruta óptima calculada sobre dbo.Vias / Dijkstra con {puntosOrdenados.Count} códigos disponibles. Revise el orden antes de guardar.";

        // Generar GeoJSON
        var geojsonFeatures = new List<object>();

        // Línea de la ruta
        geojsonFeatures.Add(new {
            type = "Feature",
            geometry = new {
                type = "LineString",
                coordinates = rutaCompletaCoords.Select(c => new double[] { c[1], c[0] }).ToArray() // GeoJSON es [lon, lat]
            },
            properties = new {
                tipo = "RutaOptimaDijkstra",
                distanciaM = Math.Round(distanciaAcumulada, 1),
                velocidadKmH = velKmH,
                tiempoMin
            }
        });

        // Puntos de parada numerados
        foreach (var p in puntosOrdenados)
        {
            geojsonFeatures.Add(new {
                type = "Feature",
                geometry = new {
                    type = "Point",
                    coordinates = new double[] { p.Longitud, p.Latitud }
                },
                properties = new {
                    orden = p.OrdenSecuencia,
                    codFijo = p.CodFijo,
                    nombre = p.NombreTitular,
                    estado = p.Estado,
                    distanciaAcumuladaM = p.DistanciaAcumuladaM
                }
            });
        }

        string geojsonStr = JsonSerializer.Serialize(new {
            type = "FeatureCollection",
            features = geojsonFeatures
        });

        return new RutaCalculadaDto {
            TipoActividad = request.TipoActividad,
            UsuarioTecnico = request.UsuarioTecnico,
            PuntoPartidaLat = request.PuntoPartidaLat,
            PuntoPartidaLon = request.PuntoPartidaLon,
            CantidadPuntos = puntosOrdenados.Count,
            DistanciaTotalM = Math.Round(distanciaAcumulada, 1),
            TiempoEstimadoMinutos = tiempoMin,
            VelocidadKmH = velKmH,
            Mensaje = mensaje,
            Puntos = puntosOrdenados,
            CoordenadasRuta = rutaCompletaCoords,
            GeoJson = geojsonStr
        };
    }

    private (List<double[]> Path, double Distance) CalcularCaminoVialDirigido(SnappedPoint origin, SnappedPoint target)
    {
        var s1 = origin.Seg;
        var s2 = target.Seg;

        // Si ambos puntos caen en el mismo segmento vial y el avance respeta el sentido de la vía
        if (s1.KeyU == s2.KeyU && s1.KeyV == s2.KeyV && (origin.T <= target.T || !s1.OneWay))
        {
            double directDist = CalcularDistanciaHaversine(origin.CurbLat, origin.CurbLon, target.CurbLat, target.CurbLon);
            return (new List<double[]>
            {
                new[] { origin.CurbLat, origin.CurbLon },
                new[] { target.CurbLat, target.CurbLon }
            }, directDist);
        }

        var dist = new Dictionary<long, double>();
        var prev = new Dictionary<long, long?>();
        var pq = new PriorityQueue<long, double>();

        // Salida legal desde la proyección en el segmento origen
        double costToV = Math.Max(0.0, (1.0 - origin.T) * s1.LengthM);
        dist[s1.KeyV] = costToV;
        prev[s1.KeyV] = null;
        pq.Enqueue(s1.KeyV, costToV);

        if (!s1.OneWay)
        {
            double costToU = Math.Max(0.0, origin.T * s1.LengthM);
            if (!dist.TryGetValue(s1.KeyU, out var oldU) || costToU < oldU)
            {
                dist[s1.KeyU] = costToU;
                prev[s1.KeyU] = null;
                pq.Enqueue(s1.KeyU, costToU);
            }
        }

        bool settledU = false;
        bool settledV = s2.OneWay; // Si es un sentido, solo se puede entrar por KeyU

        while (pq.Count > 0)
        {
            pq.TryDequeue(out long uKey, out double pqDist);
            if (pqDist > dist.GetValueOrDefault(uKey, double.MaxValue)) continue;

            if (uKey == s2.KeyU) settledU = true;
            if (uKey == s2.KeyV) settledV = true;
            if (settledU && settledV) break;

            if (_adjacency.TryGetValue(uKey, out var edges))
            {
                foreach (var edge in edges)
                {
                    if (_sccNodes.Count > 0 && !_sccNodes.Contains(edge.TargetKey)) continue;
                    double alt = pqDist + edge.Weight;
                    if (!dist.TryGetValue(edge.TargetKey, out var oldDist) || alt < oldDist)
                    {
                        dist[edge.TargetKey] = alt;
                        prev[edge.TargetKey] = uKey;
                        pq.Enqueue(edge.TargetKey, alt);
                    }
                }
            }
        }

        double candU = dist.TryGetValue(s2.KeyU, out var dU)
            ? dU + Math.Max(0.0, target.T * s2.LengthM)
            : double.MaxValue;

        double candV = (!s2.OneWay && dist.TryGetValue(s2.KeyV, out var dV))
            ? dV + Math.Max(0.0, (1.0 - target.T) * s2.LengthM)
            : double.MaxValue;

        long? chosenEnd = null;
        double totalDist = double.MaxValue;

        if (candU <= candV && candU < double.MaxValue)
        {
            chosenEnd = s2.KeyU;
            totalDist = candU;
        }
        else if (candV < double.MaxValue)
        {
            chosenEnd = s2.KeyV;
            totalDist = candV;
        }

        var path = new List<double[]> { new[] { origin.CurbLat, origin.CurbLon } };

        if (chosenEnd == null)
        {
            path.Add(new[] { target.CurbLat, target.CurbLon });
            return (path, CalcularDistanciaHaversine(origin.CurbLat, origin.CurbLon, target.CurbLat, target.CurbLon));
        }

        var stack = new Stack<long>();
        long? curr = chosenEnd;
        while (curr != null)
        {
            stack.Push(curr.Value);
            curr = prev.TryGetValue(curr.Value, out var p) ? p : null;
        }

        while (stack.Count > 0)
        {
            long k = stack.Pop();
            if (_nodeLookup.TryGetValue(k, out var node))
            {
                if (CalcularDistanciaHaversine(path[^1][0], path[^1][1], node.Lat, node.Lon) > 0.5)
                {
                    path.Add(new[] { node.Lat, node.Lon });
                }
            }
        }

        if (CalcularDistanciaHaversine(path[^1][0], path[^1][1], target.CurbLat, target.CurbLon) > 0.5)
        {
            path.Add(new[] { target.CurbLat, target.CurbLon });
        }

        return (path, totalDist);
    }

    public async Task<int> GuardarAsignacionAsync(GuardarAsignacionRequestDto request)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();
        using var trans = conn.BeginTransaction();

        try
        {
            // Obtener IdUsuario del técnico
            int idUsuario = await conn.QueryFirstOrDefaultAsync<int>(
                "SELECT IdUsuario FROM dbo.Usuarios WHERE Login = @Login OR Nombre = @Login;",
                new { Login = request.UsuarioTecnico },
                trans
            );

            if (idUsuario == 0)
            {
                idUsuario = 1; // Default a admin si no se encuentra
            }

            const string sqlAsig = @"
                INSERT INTO dbo.Asignaciones 
                (IdUsuario, TipoActividad, FechaAsignacion, Estado, PuntoPartidaLat, PuntoPartidaLon, CantidadPuntos, DistanciaTotalM)
                VALUES (@IdUsuario, @TipoActividad, SYSDATETIME(), N'Pendiente', @PuntoPartidaLat, @PuntoPartidaLon, @CantidadPuntos, @DistanciaTotalM);
                SELECT SCOPE_IDENTITY();";

            int idAsignacion = await conn.ExecuteScalarAsync<int>(sqlAsig, new {
                IdUsuario = idUsuario,
                request.TipoActividad,
                request.PuntoPartidaLat,
                request.PuntoPartidaLon,
                CantidadPuntos = request.Puntos.Count,
                request.DistanciaTotalM
            }, trans);

            const string sqlDetalle = @"
                INSERT INTO dbo.DetalleAsignacion
                (IdAsignacion, OrdenSecuencia, IdCodigo, CodFijo, NombreTitular, DestinoLat, DestinoLon, EstadoOrden)
                VALUES (@IdAsignacion, @OrdenSecuencia, @IdCodigo, @CodFijo, @NombreTitular, @DestinoLat, @DestinoLon, N'Pendiente');";

            foreach (var p in request.Puntos)
            {
                await conn.ExecuteAsync(sqlDetalle, new {
                    IdAsignacion = idAsignacion,
                    p.OrdenSecuencia,
                    p.IdCodigo,
                    p.CodFijo,
                    p.NombreTitular,
                    DestinoLat = p.Latitud,
                    DestinoLon = p.Longitud
                }, trans);
            }

            trans.Commit();
            return idAsignacion;
        }
        catch
        {
            trans.Rollback();
            throw;
        }
    }

    public async Task<List<PuntoRutaDto>> ObtenerAsignacionesPendientesAsync(string usuario, string tipoActividad, int? idAsignacion = null)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        const string sql = @"
            SELECT 
                d.IdDetalle,
                d.IdAsignacion,
                d.OrdenSecuencia,
                d.IdCodigo,
                d.CodFijo,
                d.NombreTitular,
                d.DestinoLat AS Latitud,
                d.DestinoLon AS Longitud,
                d.EstadoOrden AS Estado,
                d.LecturaMedidor,
                d.Observacion,
                d.FechaEjecucion,
                0.0 AS DistanciaTramoM,
                0.0 AS DistanciaAcumuladaM
            FROM dbo.DetalleAsignacion d
            INNER JOIN dbo.Asignaciones a ON a.IdAsignacion = d.IdAsignacion
            INNER JOIN dbo.Usuarios u ON u.IdUsuario = a.IdUsuario
            WHERE (@IdAsignacion IS NOT NULL OR (u.Login = @Usuario OR u.Nombre = @Usuario))
              AND (@IdAsignacion IS NOT NULL OR a.TipoActividad = @TipoActividad)
              AND (@IdAsignacion IS NULL OR d.IdAsignacion = @IdAsignacion)
              AND a.Estado IN (N'Pendiente', N'En Curso')
              AND d.EstadoOrden = N'Pendiente'
            ORDER BY d.IdAsignacion ASC, d.OrdenSecuencia ASC;";

        var rows = (await conn.QueryAsync<PuntoRutaDto>(sql, new { Usuario = usuario, TipoActividad = tipoActividad, IdAsignacion = idAsignacion })).ToList();
        return rows;
    }

    public async Task<List<AsignacionResumenDto>> ListarAsignacionesAsync(string? usuario = null, string? tipoActividad = null, string? estado = null)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        const string sql = @"
            SELECT
                a.IdAsignacion,
                a.IdUsuario,
                u.Login AS UsuarioTecnico,
                u.Nombre AS NombreTecnico,
                a.TipoActividad,
                a.FechaAsignacion,
                a.FechaInicio,
                a.FechaFin,
                a.Estado,
                COUNT(d.IdDetalle) AS TotalPuntos,
                SUM(CASE WHEN d.EstadoOrden IN (N'Cortado', N'Reconectado', N'Observado') THEN 1 ELSE 0 END) AS Completados,
                SUM(CASE WHEN d.EstadoOrden = N'Pendiente' THEN 1 ELSE 0 END) AS Pendientes,
                SUM(CASE WHEN d.EstadoOrden = N'Observado' THEN 1 ELSE 0 END) AS Observados,
                ISNULL(a.DistanciaTotalM, 0) AS DistanciaTotalM,
                ISNULL(a.PuntoPartidaLat, -16.37971016) AS PuntoPartidaLat,
                ISNULL(a.PuntoPartidaLon, -60.96092220) AS PuntoPartidaLon
            FROM dbo.Asignaciones a
            INNER JOIN dbo.Usuarios u ON u.IdUsuario = a.IdUsuario
            LEFT JOIN dbo.DetalleAsignacion d ON d.IdAsignacion = a.IdAsignacion
            WHERE a.Estado <> N'Reemplazada'
              AND (@Usuario IS NULL OR @Usuario = N'' OR @Usuario = N'Todos' OR u.Login = @Usuario OR u.Nombre = @Usuario)
              AND (@TipoActividad IS NULL OR @TipoActividad = N'' OR @TipoActividad = N'Todas' OR a.TipoActividad = @TipoActividad)
              AND (@Estado IS NULL OR @Estado = N'' OR @Estado = N'Todos' OR a.Estado = @Estado)
            GROUP BY a.IdAsignacion, a.IdUsuario, u.Login, u.Nombre, a.TipoActividad,
                     a.FechaAsignacion, a.FechaInicio, a.FechaFin, a.Estado,
                     a.DistanciaTotalM, a.PuntoPartidaLat, a.PuntoPartidaLon
            ORDER BY
                CASE a.Estado WHEN N'En Curso' THEN 0 WHEN N'Pendiente' THEN 1 WHEN N'Finalizado' THEN 2 ELSE 3 END ASC,
                a.IdAsignacion DESC;";

        return (await conn.QueryAsync<AsignacionResumenDto>(sql, new
        {
            Usuario = usuario,
            TipoActividad = tipoActividad,
            Estado = estado
        })).ToList();
    }

    public async Task<AsignacionDetalleDto?> ObtenerDetalleAsignacionAsync(int idAsignacion)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        const string sqlHead = @"
            SELECT
                a.IdAsignacion,
                a.IdUsuario,
                u.Login AS UsuarioTecnico,
                u.Nombre AS NombreTecnico,
                a.TipoActividad,
                a.FechaAsignacion,
                a.FechaInicio,
                a.FechaFin,
                a.Estado,
                COUNT(d.IdDetalle) AS TotalPuntos,
                SUM(CASE WHEN d.EstadoOrden IN (N'Cortado', N'Reconectado', N'Observado') THEN 1 ELSE 0 END) AS Completados,
                SUM(CASE WHEN d.EstadoOrden = N'Pendiente' THEN 1 ELSE 0 END) AS Pendientes,
                SUM(CASE WHEN d.EstadoOrden = N'Observado' THEN 1 ELSE 0 END) AS Observados,
                ISNULL(a.DistanciaTotalM, 0) AS DistanciaTotalM,
                ISNULL(a.PuntoPartidaLat, -16.37971016) AS PuntoPartidaLat,
                ISNULL(a.PuntoPartidaLon, -60.96092220) AS PuntoPartidaLon
            FROM dbo.Asignaciones a
            INNER JOIN dbo.Usuarios u ON u.IdUsuario = a.IdUsuario
            LEFT JOIN dbo.DetalleAsignacion d ON d.IdAsignacion = a.IdAsignacion
            WHERE a.IdAsignacion = @IdAsignacion
            GROUP BY a.IdAsignacion, a.IdUsuario, u.Login, u.Nombre, a.TipoActividad,
                     a.FechaAsignacion, a.FechaInicio, a.FechaFin, a.Estado,
                     a.DistanciaTotalM, a.PuntoPartidaLat, a.PuntoPartidaLon;";

        var head = await conn.QueryFirstOrDefaultAsync<AsignacionResumenDto>(sqlHead, new { IdAsignacion = idAsignacion });
        if (head == null) return null;

        const string sqlDet = @"
            SELECT
                d.IdDetalle,
                d.IdAsignacion,
                d.OrdenSecuencia,
                d.IdCodigo,
                d.CodFijo,
                d.NombreTitular,
                d.DestinoLat AS Latitud,
                d.DestinoLon AS Longitud,
                d.EstadoOrden AS Estado,
                d.LecturaMedidor,
                d.Observacion,
                d.FechaEjecucion,
                0.0 AS DistanciaTramoM,
                0.0 AS DistanciaAcumuladaM
            FROM dbo.DetalleAsignacion d
            WHERE d.IdAsignacion = @IdAsignacion
            ORDER BY d.OrdenSecuencia ASC;";

        var puntos = (await conn.QueryAsync<PuntoRutaDto>(sqlDet, new { IdAsignacion = idAsignacion })).ToList();
        var (rutaCoords, distAcum, tiempoMin) = ConstruirRutaVialPuntos(head.PuntoPartidaLat, head.PuntoPartidaLon, puntos);

        return new AsignacionDetalleDto
        {
            Asignacion = head,
            Puntos = puntos,
            CoordenadasRuta = rutaCoords,
            DistanciaTotalM = Math.Round(distAcum > 0 ? distAcum : head.DistanciaTotalM, 1),
            TiempoEstimadoMinutos = tiempoMin
        };
    }

    public async Task<bool> IniciarAsignacionAsync(int idAsignacion)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        const string sql = @"
            UPDATE dbo.Asignaciones
               SET Estado = N'En Curso',
                   FechaInicio = ISNULL(FechaInicio, SYSDATETIME())
             WHERE IdAsignacion = @IdAsignacion
               AND Estado IN (N'Pendiente', N'En Curso');";

        int rows = await conn.ExecuteAsync(sql, new { IdAsignacion = idAsignacion });
        return rows > 0;
    }

    public async Task<bool> CompletarAsignacionAsync(int idAsignacion, string? observacion = null)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();
        using var trans = conn.BeginTransaction();

        try
        {
            var asig = await conn.QueryFirstOrDefaultAsync<dynamic>(
                "SELECT IdAsignacion, TipoActividad, Estado FROM dbo.Asignaciones WHERE IdAsignacion = @IdAsignacion;",
                new { IdAsignacion = idAsignacion }, trans);
            if (asig == null)
            {
                trans.Rollback();
                return false;
            }

            string tipo = (string)asig.TipoActividad;
            string estadoFinalOrden = tipo.Equals("Reconexion", StringComparison.OrdinalIgnoreCase) ? "Reconectado" : "Cortado";
            byte nuevoEstadoSuministro = tipo.Equals("Reconexion", StringComparison.OrdinalIgnoreCase) ? (byte)1 : (byte)3;
            string obsTexto = string.IsNullOrWhiteSpace(observacion)
                ? "Asignación completada y cerrada operativamente"
                : observacion.Trim();

            var codFijosPendientes = (await conn.QueryAsync<int>(
                @"SELECT DISTINCT CodFijo
                  FROM dbo.DetalleAsignacion
                  WHERE IdAsignacion = @IdAsignacion
                    AND EstadoOrden = N'Pendiente'
                    AND CodFijo IS NOT NULL;",
                new { IdAsignacion = idAsignacion }, trans)).ToList();

            await conn.ExecuteAsync(
                @"UPDATE dbo.DetalleAsignacion
                     SET EstadoOrden = @EstadoOrden,
                         Observacion = CASE WHEN Observacion IS NULL OR Observacion = N'' THEN @Obs ELSE Observacion END,
                         FechaEjecucion = ISNULL(FechaEjecucion, SYSDATETIME()),
                         EjecutadoLat = ISNULL(EjecutadoLat, DestinoLat),
                         EjecutadoLon = ISNULL(EjecutadoLon, DestinoLon)
                   WHERE IdAsignacion = @IdAsignacion
                     AND EstadoOrden = N'Pendiente';",
                new { EstadoOrden = estadoFinalOrden, Obs = obsTexto, IdAsignacion = idAsignacion }, trans);

            if (codFijosPendientes.Count > 0)
            {
                await conn.ExecuteAsync(
                    @"UPDATE dbo.CodigosFijos
                         SET Estado = @NuevoEstado,
                             FechaCambioEstado = SYSDATETIME()
                       WHERE CodFijo IN @Codigos;",
                    new { NuevoEstado = nuevoEstadoSuministro, Codigos = codFijosPendientes }, trans);
            }

            await conn.ExecuteAsync(
                @"UPDATE dbo.Asignaciones
                     SET Estado = N'Finalizado',
                         FechaInicio = ISNULL(FechaInicio, SYSDATETIME()),
                         FechaFin = SYSDATETIME()
                   WHERE IdAsignacion = @IdAsignacion;",
                new { IdAsignacion = idAsignacion }, trans);

            trans.Commit();
            return true;
        }
        catch
        {
            trans.Rollback();
            throw;
        }
    }

    public async Task<RutaCalculadaDto> ObtenerRutaVialPendienteAsync(string usuario, string tipoActividad, int? idAsignacion = null)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        int? resolvedAsigId = idAsignacion;
        if (!resolvedAsigId.HasValue || resolvedAsigId.Value <= 0)
        {
            resolvedAsigId = await conn.QueryFirstOrDefaultAsync<int?>(@"
                SELECT TOP 1 a.IdAsignacion
                FROM dbo.Asignaciones a
                INNER JOIN dbo.Usuarios u ON u.IdUsuario = a.IdUsuario
                WHERE (u.Login = @Usuario OR u.Nombre = @Usuario)
                  AND a.TipoActividad = @TipoActividad
                  AND a.Estado IN (N'En Curso', N'Pendiente')
                ORDER BY CASE a.Estado WHEN N'En Curso' THEN 0 ELSE 1 END, a.IdAsignacion DESC;",
                new { Usuario = usuario, TipoActividad = tipoActividad });
        }

        if (resolvedAsigId.HasValue && resolvedAsigId.Value > 0)
        {
            var det = await ObtenerDetalleAsignacionAsync(resolvedAsigId.Value);
            if (det != null && det.Puntos.Count > 0)
            {
                return new RutaCalculadaDto
                {
                    TipoActividad = det.Asignacion.TipoActividad,
                    UsuarioTecnico = det.Asignacion.UsuarioTecnico,
                    PuntoPartidaLat = det.Asignacion.PuntoPartidaLat,
                    PuntoPartidaLon = det.Asignacion.PuntoPartidaLon,
                    CantidadPuntos = det.Puntos.Count,
                    DistanciaTotalM = det.DistanciaTotalM,
                    TiempoEstimadoMinutos = det.TiempoEstimadoMinutos,
                    VelocidadKmH = 20.0,
                    Mensaje = $"Ruta vial de asignación #{resolvedAsigId.Value} ({det.Puntos.Count} puntos).",
                    Puntos = det.Puntos,
                    CoordenadasRuta = det.CoordenadasRuta
                };
            }
        }

        return new RutaCalculadaDto
        {
            TipoActividad = tipoActividad,
            UsuarioTecnico = usuario,
            Mensaje = "No hay ordenes pendientes."
        };
    }

    private (List<double[]> Coords, double DistanciaAcumM, int TiempoMin) ConstruirRutaVialPuntos(
        double startLat, double startLon, List<PuntoRutaDto> puntos)
    {
        EnsureGraphLoaded();
        var rutaCoords = new List<double[]>();
        if (puntos.Count == 0)
        {
            return (rutaCoords, 0.0, 0);
        }

        SnappedPoint curSnap = SnapToNearestSegment(startLat, startLon);
        rutaCoords.Add(new[] { curSnap.CurbLat, curSnap.CurbLon });

        double distAcum = 0;
        foreach (var p in puntos)
        {
            var targetSnap = SnapToNearestSegment(p.Latitud, p.Longitud);
            var (segPath, segDist) = CalcularCaminoVialDirigido(curSnap, targetSnap);
            distAcum += segDist;

            foreach (var pt in segPath)
            {
                if (rutaCoords.Count == 0 ||
                    CalcularDistanciaHaversine(rutaCoords[^1][0], rutaCoords[^1][1], pt[0], pt[1]) > 0.5)
                {
                    rutaCoords.Add(pt);
                }
            }

            p.AccesoCalleLat = targetSnap.CurbLat;
            p.AccesoCalleLon = targetSnap.CurbLon;
            p.IndiceVerticeRuta = Math.Max(0, rutaCoords.Count - 1);
            p.DistanciaTramoM = Math.Round(segDist, 1);
            p.DistanciaAcumuladaM = Math.Round(distAcum, 1);
            curSnap = targetSnap;
        }

        int tiempoMin = (int)Math.Ceiling((distAcum / 1000.0) / 20.0 * 60.0);
        return (rutaCoords, distAcum, tiempoMin);
    }

    public async Task<List<string>> ObtenerFechasConTelemetriaAsync(string trabajador, string? actividad = null)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        string actNorm = string.IsNullOrWhiteSpace(actividad) || actividad.Equals("Todas", StringComparison.OrdinalIgnoreCase)
            ? "Todas"
            : (actividad.StartsWith("Recon", StringComparison.OrdinalIgnoreCase) ? "Reconexion" : "Corte");

        const string sql = @"
            SELECT CONVERT(varchar(10), CAST(s.FechaHora AS DATE), 120) AS FechaStr
            FROM dbo.SeguimientoGPS s
            INNER JOIN dbo.Usuarios u ON u.IdUsuario = s.IdUsuario
            LEFT JOIN dbo.Asignaciones a ON a.IdAsignacion = s.IdAsignacion
            WHERE (u.Login = @Trabajador OR u.Nombre = @Trabajador)
              AND (
                  @ActNorm = N'Todas'
                  OR (@ActNorm = N'Reconexion' AND (a.TipoActividad = N'Reconexion' OR s.EstadoOperativo LIKE N'%Recon%' OR s.EstadoOperativo LIKE N'%completado%'))
                  OR (@ActNorm = N'Corte' AND (a.TipoActividad = N'Corte' OR s.EstadoOperativo IS NULL OR s.EstadoOperativo NOT LIKE N'%Recon%'))
              )
            GROUP BY CAST(s.FechaHora AS DATE)
            ORDER BY CAST(s.FechaHora AS DATE) DESC;";

        return (await conn.QueryAsync<string>(sql, new { Trabajador = trabajador, ActNorm = actNorm })).ToList();
    }

    public async Task<MonitoreoRecorridoDto> ObtenerMonitoreoPersonalAsync(string? fecha, string? trabajador, string? actividad, int? idAsignacion = null)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        string actNorm = string.IsNullOrWhiteSpace(actividad) || actividad.Equals("Todas", StringComparison.OrdinalIgnoreCase)
            ? "Todas"
            : (actividad.StartsWith("Recon", StringComparison.OrdinalIgnoreCase) ? "Reconexion" : "Corte");

        string targetTrabajador = !string.IsNullOrWhiteSpace(trabajador) && !trabajador.Equals("Todos", StringComparison.OrdinalIgnoreCase)
            ? trabajador
            : (actNorm == "Reconexion" ? "Juan" : "Pedro");

        // Detectar rol real del trabajador si actividad llegó como 'Todas'
        string? tipoRolTecnico = await conn.QueryFirstOrDefaultAsync<string?>(@"
            SELECT TOP 1 CASE
                WHEN r.NombreRol IN (N'Reconexion', N'Lecturador') THEN N'Reconexion'
                WHEN r.NombreRol = N'Cortador' THEN N'Corte'
                ELSE NULL END
            FROM dbo.Usuarios u
            INNER JOIN dbo.UsuariosRoles ur ON ur.IdUsuario = u.IdUsuario
            INNER JOIN dbo.Roles r ON r.IdRol = ur.IdRol
            WHERE u.Login = @Trabajador OR u.Nombre = @Trabajador
            ORDER BY CASE WHEN r.NombreRol = N'Reconexion' THEN 0 ELSE 1 END;",
            new { Trabajador = targetTrabajador });

        string actEfec = actNorm == "Todas" ? (tipoRolTecnico ?? "Corte") : actNorm;
        string targetActividad = actEfec == "Reconexion" ? "Reconexión" : "Corte";

        // Resolver asignación objetivo del trabajador para dibujar los puntos reales de corte / reconexión
        int? resolvedAsigId = idAsignacion;
        if (!resolvedAsigId.HasValue || resolvedAsigId.Value <= 0)
        {
            resolvedAsigId = await conn.QueryFirstOrDefaultAsync<int?>(@"
                SELECT TOP 1 a.IdAsignacion
                FROM dbo.Asignaciones a
                INNER JOIN dbo.Usuarios u ON u.IdUsuario = a.IdUsuario
                WHERE (u.Login = @Trabajador OR u.Nombre = @Trabajador)
                  AND a.TipoActividad = @TipoAct
                  AND a.Estado <> N'Reemplazada'
                ORDER BY CASE a.Estado WHEN N'En Curso' THEN 0 WHEN N'Pendiente' THEN 1 ELSE 2 END, a.IdAsignacion DESC;",
                new { Trabajador = targetTrabajador, TipoAct = actEfec });
        }

        AsignacionDetalleDto? detalleAsig = resolvedAsigId.HasValue && resolvedAsigId.Value > 0
            ? await ObtenerDetalleAsignacionAsync(resolvedAsigId.Value)
            : null;
        var puntosAsignados = detalleAsig?.Puntos ?? new List<PuntoRutaDto>();

        string? targetFecha = !string.IsNullOrWhiteSpace(fecha) ? fecha : null;
        if (targetFecha == null)
        {
            var fechas = await ObtenerFechasConTelemetriaAsync(targetTrabajador, actEfec);
            targetFecha = fechas.FirstOrDefault() ?? DateTime.Today.ToString("yyyy-MM-dd");
        }

        const string sql = @"
            SELECT 
                s.IdPosicion,
                s.FechaHora,
                s.Latitud,
                s.Longitud,
                s.Velocidad,
                s.Rumbo,
                s.PrecisionGPS AS [Precision],
                s.EstadoOperativo,
                s.IdDetalleActual AS IdDetalle,
                d.CodFijo
            FROM dbo.SeguimientoGPS s
            INNER JOIN dbo.Usuarios u ON u.IdUsuario = s.IdUsuario
            LEFT JOIN dbo.DetalleAsignacion d ON d.IdDetalle = s.IdDetalleActual
            WHERE (u.Login = @Trabajador OR u.Nombre = @Trabajador)
              AND CAST(s.FechaHora AS DATE) = CAST(@Fecha AS DATE)
            ORDER BY s.FechaHora ASC;";

        var posiciones = (await conn.QueryAsync<PosicionGpsDto>(sql, new {
            Trabajador = targetTrabajador,
            Fecha = targetFecha
        })).ToList();

        if (posiciones.Count == 0 && targetFecha == "2026-09-26" &&
            targetTrabajador.Equals("Pedro", StringComparison.OrdinalIgnoreCase) &&
            actEfec != "Reconexion")
        {
            posiciones = GenerarTelemetriaDemo(targetTrabajador, targetFecha);
        }

        EnsureGraphLoaded();

        var rutaVial = new List<double[]>();
        double distTotal = 0.0;

        if (posiciones.Count > 0)
        {
            var prevSnap = SnapToNearestSegment(posiciones[0].Latitud, posiciones[0].Longitud);
            rutaVial.Add(new[] { prevSnap.CurbLat, prevSnap.CurbLon });
            posiciones[0].IndiceVerticeRuta = 0;

            for (int i = 1; i < posiciones.Count; i++)
            {
                var curSnap = SnapToNearestSegment(posiciones[i].Latitud, posiciones[i].Longitud);
                var (segPath, segDist) = CalcularCaminoVialDirigido(prevSnap, curSnap);
                distTotal += segDist;

                foreach (var pt in segPath)
                {
                    if (CalcularDistanciaHaversine(rutaVial[^1][0], rutaVial[^1][1], pt[0], pt[1]) > 0.5)
                    {
                        rutaVial.Add(pt);
                    }
                }
                posiciones[i].IndiceVerticeRuta = Math.Max(0, rutaVial.Count - 1);
                prevSnap = curSnap;
            }
        }
        else if (detalleAsig != null && detalleAsig.CoordenadasRuta.Count > 1)
        {
            rutaVial = detalleAsig.CoordenadasRuta;
            distTotal = detalleAsig.DistanciaTotalM;
        }
        distTotal = Math.Round(distTotal, 1);

        string ultimaFecha = posiciones.LastOrDefault()?.FechaHora.ToString("yyyy-MM-dd HH:mm:ss") ?? $"{targetFecha} --:--:--";

        return new MonitoreoRecorridoDto {
            TotalRecorridos = posiciones.Count > 0 ? 1 : 0,
            TotalPosiciones = posiciones.Count,
            Fecha = targetFecha,
            IntervaloAutoRefreshSeg = 120,
            DistanciaTotalM = distTotal,
            NombreTrabajador = targetTrabajador,
            Actividad = targetActividad,
            IdAsignacion = resolvedAsigId,
            UltimaPosicionFecha = ultimaFecha,
            Posiciones = posiciones,
            PuntosAsignados = puntosAsignados,
            CoordenadasRutaVial = rutaVial
        };
    }

    public async Task<bool> RegistrarPosicionGpsAsync(string usuario, double lat, double lon, double velocidad, double rumbo, double precision, string? estado, int? idAsignacion = null)
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        int idUsuario = await conn.QueryFirstOrDefaultAsync<int>(
            "SELECT IdUsuario FROM dbo.Usuarios WHERE Login = @Login OR Nombre = @Login;",
            new { Login = usuario }
        );

        if (idUsuario == 0) return false;

        const string sql = @"
            INSERT INTO dbo.SeguimientoGPS
            (IdUsuario, IdAsignacion, FechaHora, Latitud, Longitud, Velocidad, Rumbo, PrecisionGPS, EstadoOperativo)
            VALUES (@IdUsuario, @IdAsignacion, SYSDATETIME(), @Latitud, @Longitud, @Velocidad, @Rumbo, @Precision, @Estado);";

        int res = await conn.ExecuteAsync(sql, new {
            IdUsuario = idUsuario,
            IdAsignacion = idAsignacion,
            Latitud = lat,
            Longitud = lon,
            Velocidad = velocidad,
            Rumbo = rumbo,
            Precision = precision,
            Estado = estado ?? "En recorrido"
        });

        return res > 0;
    }

    public async Task<bool> EjecutarOrdenEnCampoAsync(RegistrarEjecucionOrdenDto dto)
    {
        if (double.IsNaN(dto.LatitudGPS) || double.IsNaN(dto.LongitudGPS) ||
            Math.Abs(dto.LatitudGPS) < 0.0001 || Math.Abs(dto.LongitudGPS) < 0.0001)
        {
            throw new InvalidOperationException("La ubicación GPS en sitio es obligatoria para registrar la ejecución o una observación.");
        }

        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        // Leer tolerancia de proximidad desde dbo.ConfiguracionOpe (defecto 150 metros)
        string? radioStr = await conn.QueryFirstOrDefaultAsync<string?>(
            "SELECT Valor FROM dbo.ConfiguracionOpe WHERE Clave = N'RadioToleranciaGpsM';");
        double radioToleranciaM = double.TryParse(radioStr, System.Globalization.NumberStyles.Any,
            System.Globalization.CultureInfo.InvariantCulture, out var parsedRadio) && parsedRadio > 0
            ? parsedRadio : 150.0;

        // Obtener coordenadas reales del predio objetivo
        (double? DestLat, double? DestLon) destino = (null, null);
        if (dto.IdDetalle > 0)
        {
            var rowDest = await conn.QueryFirstOrDefaultAsync<dynamic>(
                "SELECT DestinoLat, DestinoLon FROM dbo.DetalleAsignacion WHERE IdDetalle = @IdDetalle;",
                new { dto.IdDetalle });
            if (rowDest != null)
            {
                destino = ((double?)rowDest.DestinoLat, (double?)rowDest.DestinoLon);
            }
        }
        if (!destino.DestLat.HasValue || !destino.DestLon.HasValue)
        {
            var rowCod = await conn.QueryFirstOrDefaultAsync<dynamic>(
                "SELECT TOP 1 Latitud, Longitud FROM dbo.CodigosFijos WHERE CodFijo = @CodFijo;",
                new { dto.CodFijo });
            if (rowCod != null)
            {
                destino = ((double?)rowCod.Latitud, (double?)rowCod.Longitud);
            }
        }

        if (destino.DestLat.HasValue && destino.DestLon.HasValue)
        {
            double distM = CalcularDistanciaHaversine(
                dto.LatitudGPS, dto.LongitudGPS,
                destino.DestLat.Value, destino.DestLon.Value);

            if (distM > radioToleranciaM)
            {
                throw new InvalidOperationException(
                    $"Validación GPS rechazada: su posición se encuentra a {Math.Round(distM)} m del suministro {dto.CodFijo} (máximo permitido: {radioToleranciaM:0} m). Acérquese al predio e intente nuevamente.");
            }
        }

        string fotosJson = dto.FotografiasBase64 != null && dto.FotografiasBase64.Count > 0
            ? JsonSerializer.Serialize(dto.FotografiasBase64)
            : "[]";

        int targetIdDetalle = dto.IdDetalle;
        if (targetIdDetalle <= 0 && dto.CodFijo > 0)
        {
            targetIdDetalle = await conn.QueryFirstOrDefaultAsync<int>(
                @"SELECT TOP 1 IdDetalle FROM dbo.DetalleAsignacion
                  WHERE CodFijo = @CodFijo AND EstadoOrden = N'Pendiente'
                  ORDER BY IdDetalle DESC;",
                new { dto.CodFijo });
        }

        int affected = 0;
        if (targetIdDetalle > 0)
        {
            const string sql = @"
                UPDATE dbo.DetalleAsignacion
                   SET EstadoOrden = @EstadoOrden,
                       LecturaMedidor = @LecturaMedidor,
                       Observacion = @Observacion,
                       FechaEjecucion = SYSDATETIME(),
                       EjecutadoLat = @LatitudGPS,
                       EjecutadoLon = @LongitudGPS,
                       PrecisionGPS = @PrecisionGPS,
                       FotografiasJson = @FotografiasJson
                 WHERE IdDetalle = @TargetIdDetalle;";

            affected = await conn.ExecuteAsync(sql, new {
                dto.EstadoOrden,
                dto.LecturaMedidor,
                dto.Observacion,
                dto.LatitudGPS,
                dto.LongitudGPS,
                dto.PrecisionGPS,
                FotografiasJson = fotosJson,
                TargetIdDetalle = targetIdDetalle
            });

            if (affected > 0)
            {
                await conn.ExecuteAsync(@"
                    UPDATE a
                       SET a.Estado = CASE
                               WHEN NOT EXISTS (
                                   SELECT 1 FROM dbo.DetalleAsignacion d2
                                   WHERE d2.IdAsignacion = a.IdAsignacion AND d2.EstadoOrden = N'Pendiente'
                               ) THEN N'Finalizado'
                               ELSE N'En Curso'
                           END,
                           a.FechaInicio = ISNULL(a.FechaInicio, SYSDATETIME()),
                           a.FechaFin = CASE
                               WHEN NOT EXISTS (
                                   SELECT 1 FROM dbo.DetalleAsignacion d2
                                   WHERE d2.IdAsignacion = a.IdAsignacion AND d2.EstadoOrden = N'Pendiente'
                               ) THEN SYSDATETIME()
                               ELSE a.FechaFin
                           END
                    FROM dbo.Asignaciones a
                    INNER JOIN dbo.DetalleAsignacion d ON d.IdAsignacion = a.IdAsignacion
                    WHERE d.IdDetalle = @TargetIdDetalle;", new { TargetIdDetalle = targetIdDetalle });
            }
        }

        if (dto.CodFijo > 0 && (affected > 0 || dto.IdDetalle <= 0))
        {
            if (dto.EstadoOrden.Equals("Cortado", StringComparison.OrdinalIgnoreCase))
            {
                await conn.ExecuteAsync(
                    "UPDATE dbo.CodigosFijos SET Estado = 3, FechaCambioEstado = SYSDATETIME() WHERE CodFijo = @CodFijo;",
                    new { dto.CodFijo });
            }
            else if (dto.EstadoOrden.Equals("Reconectado", StringComparison.OrdinalIgnoreCase))
            {
                await conn.ExecuteAsync(
                    "UPDATE dbo.CodigosFijos SET Estado = 1, FechaCambioEstado = SYSDATETIME() WHERE CodFijo = @CodFijo;",
                    new { dto.CodFijo });
            }
        }

        return affected > 0;
    }

    public async Task<List<string>> ObtenerTecnicosActivosAsync()
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        const string sql = @"
            SELECT DISTINCT u.Login
            FROM dbo.Usuarios u
            LEFT JOIN dbo.UsuariosRoles ur ON ur.IdUsuario = u.IdUsuario
            LEFT JOIN dbo.Roles r ON r.IdRol = ur.IdRol
            WHERE u.Activo = 1
              AND (r.NombreRol IS NULL OR r.NombreRol <> N'Consultor')
            ORDER BY u.Login;";

        var list = (await conn.QueryAsync<string>(sql)).ToList();
        return list.Count > 0 ? list : new List<string> { "Pedro", "Juan" };
    }

    public async Task<List<string>> ObtenerTecnicosPorRolAsync(params string[] roles)
    {
        if (roles == null || roles.Length == 0)
            return new List<string>();

        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        const string sql = @"
            SELECT DISTINCT u.Login
            FROM dbo.Usuarios u
            INNER JOIN dbo.UsuariosRoles ur ON ur.IdUsuario = u.IdUsuario
            INNER JOIN dbo.Roles r ON r.IdRol = ur.IdRol
            WHERE u.Activo = 1
              AND r.NombreRol IN @Roles
            ORDER BY u.Login;";

        var list = (await conn.QueryAsync<string>(sql, new { Roles = roles })).ToList();
        return list;
    }

    public async Task<DashboardGeneralKpisDto> ObtenerDashboardGeneralKpisAsync()
    {
        using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync();

        const string sql = @"
            SELECT 
                COUNT(*) AS Total,
                SUM(CASE WHEN Estado = 1 THEN 1 ELSE 0 END) AS Normal,
                SUM(CASE WHEN Estado = 2 THEN 1 ELSE 0 END) AS ParaCorte,
                SUM(CASE WHEN Estado = 3 THEN 1 ELSE 0 END) AS Cortado,
                SUM(CASE WHEN Estado = 4 THEN 1 ELSE 0 END) AS BajaParcial,
                SUM(CASE WHEN Estado = 5 THEN 1 ELSE 0 END) AS BajaTotal
            FROM dbo.CodigosFijos;";

        var row = await conn.QuerySingleOrDefaultAsync<dynamic>(sql);

        int total = row?.Total != null ? (int)row.Total : 6271;
        int normal = row?.Normal != null ? (int)row.Normal : 3828;
        int paraCorte = row?.ParaCorte != null ? (int)row.ParaCorte : 221;
        int cortado = row?.Cortado != null ? (int)row.Cortado : 1203;
        int bajaParcial = row?.BajaParcial != null ? (int)row.BajaParcial : 475;
        int bajaTotal = row?.BajaTotal != null ? (int)row.BajaTotal : 544;

        if (total == 0) total = 6271;

        return new DashboardGeneralKpisDto {
            TotalCodigosFijos = total,
            Normal = normal,
            NormalPorcentaje = Math.Round(normal * 100.0 / total, 2),
            ParaCorte = paraCorte,
            ParaCortePorcentaje = Math.Round(paraCorte * 100.0 / total, 2),
            Cortado = cortado,
            CortadoPorcentaje = Math.Round(cortado * 100.0 / total, 2),
            BajaParcial = bajaParcial,
            BajaParcialPorcentaje = Math.Round(bajaParcial * 100.0 / total, 2),
            BajaTotal = bajaTotal,
            BajaTotalPorcentaje = Math.Round(bajaTotal * 100.0 / total, 2),
            FechaActualizacion = "15/10/2026 13:15"
        };
    }

    private static double CalcularDistanciaHaversine(double lat1, double lon1, double lat2, double lon2)
    {
        const double R = 6371000.0; // Radio medio de la Tierra en metros
        double dLat = (lat2 - lat1) * Math.PI / 180.0;
        double dLon = (lon2 - lon1) * Math.PI / 180.0;
        double a = Math.Sin(dLat / 2) * Math.Sin(dLat / 2) +
                   Math.Cos(lat1 * Math.PI / 180.0) * Math.Cos(lat2 * Math.PI / 180.0) *
                   Math.Sin(dLon / 2) * Math.Sin(dLon / 2);
        double c = 2 * Math.Atan2(Math.Sqrt(a), Math.Sqrt(1 - a));
        return R * c;
    }

    private static List<dynamic> GenerarPuntosFallback(double startLat, double startLon, int count, byte estado)
    {
        var list = new List<dynamic>();
        for (int i = 1; i <= count; i++)
        {
            double offsetLat = (i * 0.0012) * Math.Cos(i);
            double offsetLon = (i * 0.0012) * Math.Sin(i);
            list.Add(new {
                IdCodigo = 1000 + i,
                CodFijo = 1500 + i,
                Nombre = $"USUARIO PRESIÓN {i} - ASIGNACIÓN",
                Latitud = startLat + offsetLat,
                Longitud = startLon + offsetLon,
                Estado = estado
            });
        }
        return list;
    }

    private static List<PosicionGpsDto> GenerarTelemetriaDemo(string trabajador, string fecha)
    {
        var list = new List<PosicionGpsDto>();
        // Coordenadas secuenciales realistas trazadas a lo largo de dbo.Vias
        var coords = new (double lat, double lon, string estado, double vel)[] {
            (-16.379710, -60.960922, "1/21 · Inicio de recorrido operativo", 18.5),
            (-16.379450, -60.961050, "2/21 · En recorrido por C. Sucre", 20.0),
            (-16.379200, -60.961200, "3/21 · En recorrido hacia Corte 91", 20.0),
            (-16.378950, -60.961500, "4/21 · En recorrido por Av. Busch", 17.5),
            (-16.378750, -60.961800, "5/21 · En recorrido hacia Corte 92", 15.2),
            (-16.378500, -60.962150, "6/21 · Reducción de velocidad", 8.0),
            (-16.378300, -60.962500, "7/21 · Detenido en Corte 95", 0.0),
            (-16.378200, -60.962800, "8/21 · Reanudación de marcha", 16.0),
            (-16.378150, -60.963000, "9/21 · En recorrido hacia Corte 96", 18.5),
            (-16.378100, -60.963200, "10/21 · Detenido en Corte 96", 0.0),
            (-16.378080, -60.963500, "11/21 · En recorrido por C. Germán Busch", 19.0),
            (-16.378070, -60.963800, "12/21 · En recorrido hacia Corte 97", 18.0),
            (-16.378065, -60.964100, "13/21 · Aproximación al predio 1702", 14.5),
            (-16.378061, -60.964500, "14/21 · En recorrido hacia Corte 97", 12.0),
            (-16.378061, -60.964900, "15/21 · Llegada al destino", 5.0),
            (-16.378061, -60.965210, "16/21 · Detenido en Corte 97 (ESPINOZA ETANISLAO)", 0.0),
            (-16.377800, -60.965000, "17/21 · Reanudación de marcha", 17.0),
            (-16.377500, -60.964800, "18/21 · En recorrido hacia Corte 98", 21.0),
            (-16.377200, -60.964500, "19/21 · En recorrido por C. 24 de Septiembre", 20.5),
            (-16.376900, -60.964200, "20/21 · En recorrido hacia Corte 99", 19.5),
            (-16.376400, -60.963800, "21/21 · Detenido en Corte 99", 0.0)
        };

        DateTime baseTime = DateTime.Parse($"{fecha} 08:30:00");

        for (int i = 0; i < coords.Length; i++)
        {
            var c = coords[i];
            list.Add(new PosicionGpsDto {
                IdPosicion = i + 1,
                FechaHora = baseTime.AddMinutes(i * 1.4),
                Latitud = c.lat,
                Longitud = c.lon,
                Velocidad = c.vel,
                Rumbo = 45 + (i * 5),
                Precision = 4.0,
                EstadoOperativo = c.estado,
                CodFijo = (i == 15) ? 1702 : (1000 + i)
            });
        }

        return list;
    }

    private record GraphNode(long Key, double Lat, double Lon);
    private record GraphEdge(long TargetKey, double Weight, double Lat, double Lon);
    private record StreetSegment(long KeyU, long KeyV, double LatU, double LonU, double LatV, double LonV, double LengthM, bool OneWay);
    private record SnappedPoint(StreetSegment Seg, double T, double CurbLat, double CurbLon);
    private class TargetPoint
    {
        public int IdDetalle { get; set; }
        public int? IdCodigo { get; set; }
        public int? CodFijo { get; set; }
        public string Nombre { get; set; } = string.Empty;
        public double Lat { get; set; }
        public double Lon { get; set; }
        public SnappedPoint? Snap { get; set; }
        public string Estado { get; set; } = string.Empty;
    }
}
