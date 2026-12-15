using VisorDatosSIG.Application.DTOs;
using VisorDatosSIG.Domain.Entities;

namespace VisorDatosSIG.Application.Interfaces;

public interface IAuthService
{
    Task<UsuarioInfoDto?> ValidarCredencialesAsync(string login, string password);
    bool VerificarPassword(string password, byte[] hashEsperado, byte[] salt, int iteraciones);
}

public interface IGeoDataService
{
    Task<EstadisticasCapasDto> ObtenerEstadisticasAsync();
    Task<string> ObtenerManzanasGeoJsonAsync(string? bbox = null);
    Task<string> ObtenerLotesGeoJsonAsync(string? bbox = null, int limit = 2000);
    Task<string> ObtenerViasGeoJsonAsync(string? bbox = null);
    Task<string> ObtenerCodigosFijosGeoJsonAsync(string? bbox = null, int limit = 3000);
    Task<IEnumerable<InmuebleSearchResultDto>> BuscarInmueblesAsync(string? texto, string? uv, string? mza, string? lote, string? tipoPredio = "TODOS");
    Task<FiltrosDisponiblesDto> ObtenerFiltrosDisponiblesAsync(string? uv = null);
    Task<object?> ObtenerDetalleEntidadAsync(string capa, int id);
    Task<bool> CambiarEstadoSuministroAsync(int codFijo, byte nuevoEstado, string usuario, string? motivo);
}


public interface IDijkstraRoutingService
{
    Task<RutaCalculadaDto> CalcularRutaOptimaAsync(CalcularRutaRequestDto request);
    Task<int> GuardarAsignacionAsync(GuardarAsignacionRequestDto request);
    Task<List<PuntoRutaDto>> ObtenerAsignacionesPendientesAsync(string usuario, string tipoActividad, int? idAsignacion = null);
    Task<List<AsignacionResumenDto>> ListarAsignacionesAsync(string? usuario = null, string? tipoActividad = null, string? estado = null);
    Task<AsignacionDetalleDto?> ObtenerDetalleAsignacionAsync(int idAsignacion);
    Task<bool> IniciarAsignacionAsync(int idAsignacion);
    Task<bool> CompletarAsignacionAsync(int idAsignacion, string? observacion = null);
    Task<MonitoreoRecorridoDto> ObtenerMonitoreoPersonalAsync(string? fecha, string? trabajador, string? actividad, int? idAsignacion = null);
    Task<List<string>> ObtenerFechasConTelemetriaAsync(string trabajador, string? actividad = null);
    Task<bool> RegistrarPosicionGpsAsync(string usuario, double lat, double lon, double velocidad, double rumbo, double precision, string? estado, int? idAsignacion = null);
    Task<bool> EjecutarOrdenEnCampoAsync(RegistrarEjecucionOrdenDto dto);
    Task<DashboardGeneralKpisDto> ObtenerDashboardGeneralKpisAsync();
    Task<List<string>> ObtenerTecnicosActivosAsync();
    Task<List<string>> ObtenerTecnicosPorRolAsync(params string[] roles);
    Task<RutaCalculadaDto> ObtenerRutaVialPendienteAsync(string usuario, string tipoActividad, int? idAsignacion = null);
}
