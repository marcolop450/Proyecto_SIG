namespace VisorDatosSIG.Application.DTOs;

public class LoginDto
{
    public string Usuario { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
}

public class UsuarioInfoDto
{
    public int IdUsuario { get; set; }
    public string Login { get; set; } = string.Empty;
    public string Nombre { get; set; } = string.Empty;
    public List<string> Roles { get; set; } = new();
    public List<MenuItemDto> PermisosMenu { get; set; } = new();
}

public class MenuItemDto
{
    public int IdMenu { get; set; }
    public int? IdMenuPadre { get; set; }
    public int Nivel { get; set; }
    public string NombreMenu { get; set; } = string.Empty;
    public string? Url { get; set; }
    public string? Icono { get; set; }
    public int Orden { get; set; }
    public bool PuedeVer { get; set; }
    public bool PuedeCrear { get; set; }
    public bool PuedeEditar { get; set; }
    public bool PuedeEliminar { get; set; }
    public List<MenuItemDto> Submenus { get; set; } = new();
}

public class InmuebleSearchResultDto
{
    public int? IdLote { get; set; }
    public int? IdCodigo { get; set; }
    public int? CodFijo { get; set; }
    public string? Nombre { get; set; }
    public byte Estado { get; set; }
    public bool TieneSuministro { get; set; }
    public string EstadoDesc => Estado switch
    {
        0 => "Sin Suministro",
        1 => "Normal",
        2 => "Para Corte",
        3 => "Cortado",
        4 => "Baja Parcial",
        5 => "Baja Total",
        _ => TieneSuministro ? "Normal" : "Sin Suministro"
    };
    public DateTime? FechaCambioEstado { get; set; }
    public string? UV { get; set; }
    public string? MZA { get; set; }
    public string? NroLote { get; set; }
    public double? Latitud { get; set; }
    public double? Longitud { get; set; }
}

public class EstadisticasCapasDto
{
    public int TotalManzanas { get; set; }
    public int TotalLotes { get; set; }
    public int TotalCodigosFijos { get; set; }
    public int TotalVias { get; set; }
}

public class FiltrosDisponiblesDto
{
    public List<string> ListaUV { get; set; } = new();
    public List<string> ListaMZA { get; set; } = new();
    public List<string> ListaLotes { get; set; } = new();
}

public class DashboardGeneralKpisDto
{
    public int TotalCodigosFijos { get; set; } = 6271;
    public int Normal { get; set; } = 3828;
    public double NormalPorcentaje { get; set; } = 61.04;
    public int ParaCorte { get; set; } = 221;
    public double ParaCortePorcentaje { get; set; } = 3.52;
    public int Cortado { get; set; } = 1203;
    public double CortadoPorcentaje { get; set; } = 19.18;
    public int BajaParcial { get; set; } = 475;
    public double BajaParcialPorcentaje { get; set; } = 7.57;
    public int BajaTotal { get; set; } = 544;
    public double BajaTotalPorcentaje { get; set; } = 8.67;
    public string FechaActualizacion { get; set; } = "15/10/2026 13:15";
}

public class CalcularRutaRequestDto
{
    public double PuntoPartidaLat { get; set; } = -16.37971016;
    public double PuntoPartidaLon { get; set; } = -60.96092220;
    public string TipoActividad { get; set; } = "Corte"; // 'Corte', 'Reconexion'
    public string? UsuarioTecnico { get; set; }
    public int CantidadCodigos { get; set; } = 10;
}

public class PuntoRutaDto
{
    public int IdDetalle { get; set; }
    public int IdAsignacion { get; set; }
    public int OrdenSecuencia { get; set; }
    public int? IdCodigo { get; set; }
    public int? CodFijo { get; set; }
    public string? NombreTitular { get; set; }
    public double Latitud { get; set; }
    public double Longitud { get; set; }
    public double AccesoCalleLat { get; set; }
    public double AccesoCalleLon { get; set; }
    public int IndiceVerticeRuta { get; set; }
    public string? Estado { get; set; }
    public int? LecturaMedidor { get; set; }
    public string? Observacion { get; set; }
    public DateTime? FechaEjecucion { get; set; }
    public double DistanciaTramoM { get; set; }
    public double DistanciaAcumuladaM { get; set; }
}

public class AsignacionResumenDto
{
    public int IdAsignacion { get; set; }
    public int IdUsuario { get; set; }
    public string UsuarioTecnico { get; set; } = string.Empty;
    public string NombreTecnico { get; set; } = string.Empty;
    public string TipoActividad { get; set; } = "Corte";
    public DateTime FechaAsignacion { get; set; }
    public DateTime? FechaInicio { get; set; }
    public DateTime? FechaFin { get; set; }
    public string Estado { get; set; } = "Pendiente";
    public int TotalPuntos { get; set; }
    public int Completados { get; set; }
    public int Pendientes { get; set; }
    public int Observados { get; set; }
    public double DistanciaTotalM { get; set; }
    public double PuntoPartidaLat { get; set; }
    public double PuntoPartidaLon { get; set; }
}

public class AsignacionDetalleDto
{
    public AsignacionResumenDto Asignacion { get; set; } = new();
    public List<PuntoRutaDto> Puntos { get; set; } = new();
    public List<double[]> CoordenadasRuta { get; set; } = new();
    public double DistanciaTotalM { get; set; }
    public int TiempoEstimadoMinutos { get; set; }
}

public class CompletarAsignacionRequestDto
{
    public string? Observacion { get; set; }
}

public class RutaCalculadaDto
{
    public string TipoActividad { get; set; } = "Corte";
    public string? UsuarioTecnico { get; set; }
    public double PuntoPartidaLat { get; set; }
    public double PuntoPartidaLon { get; set; }
    public int CantidadPuntos { get; set; }
    public double DistanciaTotalM { get; set; }
    public int TiempoEstimadoMinutos { get; set; }
    public double VelocidadKmH { get; set; } = 20.0;
    public string Mensaje { get; set; } = string.Empty;
    public List<PuntoRutaDto> Puntos { get; set; } = new();
    public List<double[]> CoordenadasRuta { get; set; } = new(); // [lat, lon]
    public string GeoJson { get; set; } = string.Empty;
}

public class GuardarAsignacionRequestDto
{
    public string UsuarioTecnico { get; set; } = string.Empty;
    public string TipoActividad { get; set; } = "Corte";
    public double PuntoPartidaLat { get; set; }
    public double PuntoPartidaLon { get; set; }
    public double DistanciaTotalM { get; set; }
    public List<PuntoRutaDto> Puntos { get; set; } = new();
}

public class MonitoreoRecorridoDto
{
    public int TotalRecorridos { get; set; } = 1;
    public int TotalPosiciones { get; set; } = 21;
    public string Fecha { get; set; } = "2026-09-26";
    public int IntervaloAutoRefreshSeg { get; set; } = 120;
    public double DistanciaTotalM { get; set; } = 2584.0;
    public string NombreTrabajador { get; set; } = "Pedro";
    public string Actividad { get; set; } = "Corte";
    public int? IdAsignacion { get; set; }
    public string UltimaPosicionFecha { get; set; } = "2026-09-26 08:59:00";
    public List<PosicionGpsDto> Posiciones { get; set; } = new();
    public List<PuntoRutaDto> PuntosAsignados { get; set; } = new();
    public List<double[]> CoordenadasRutaVial { get; set; } = new();
}

public class PosicionGpsDto
{
    public int IdPosicion { get; set; }
    public DateTime FechaHora { get; set; }
    public double Latitud { get; set; }
    public double Longitud { get; set; }
    public double Velocidad { get; set; }
    public double Rumbo { get; set; }
    public double Precision { get; set; }
    public string EstadoOperativo { get; set; } = string.Empty;
    public int? IdDetalle { get; set; }
    public int? CodFijo { get; set; }
    public int IndiceVerticeRuta { get; set; }
}

public class RegistrarEjecucionOrdenDto
{
    public int IdDetalle { get; set; }
    public int CodFijo { get; set; }
    public string EstadoOrden { get; set; } = "Cortado"; // 'Cortado', 'Observado'
    public int? LecturaMedidor { get; set; }
    public string? Observacion { get; set; }
    public double LatitudGPS { get; set; }
    public double LongitudGPS { get; set; }
    public double? PrecisionGPS { get; set; }
    public List<string>? FotografiasBase64 { get; set; }
}
