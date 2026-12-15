using System.Security.Claims;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VisorDatosSIG.Application.Interfaces;
using Dapper;
using VisorDatosSIG.Application.DTOs;

namespace VisorDatosSIG.Web.Controllers;

[Route("api")]
[ApiController]
public class ApiController : ControllerBase
{
    private readonly IGeoDataService _geoDataService;
    private readonly IAuthService _authService;
    private readonly IDijkstraRoutingService _routingService;

    public ApiController(IGeoDataService geoDataService, IAuthService authService, IDijkstraRoutingService routingService)
    {
        _geoDataService = geoDataService;
        _authService = authService;
        _routingService = routingService;
    }

    [HttpPost("login")]
    [AllowAnonymous]
    public async Task<IActionResult> Login([FromBody] LoginDto dto)
    {
        if (string.IsNullOrWhiteSpace(dto.Usuario) || string.IsNullOrWhiteSpace(dto.Password))
        {
            return BadRequest(new { success = false, mensaje = "Por favor ingrese usuario y contraseña." });
        }

        var userInfo = await _authService.ValidarCredencialesAsync(dto.Usuario.Trim(), dto.Password);
        if (userInfo == null)
        {
            return Unauthorized(new { success = false, mensaje = "Credenciales incorrectas o usuario inactivo." });
        }

        var claims = new List<Claim>
        {
            new(ClaimTypes.NameIdentifier, userInfo.IdUsuario.ToString()),
            new(ClaimTypes.Name, userInfo.Login),
            new("NombreCompleto", userInfo.Nombre)
        };
        foreach (var rol in userInfo.Roles)
        {
            claims.Add(new Claim(ClaimTypes.Role, rol));
        }

        var identity = new ClaimsIdentity(claims, CookieAuthenticationDefaults.AuthenticationScheme);
        var principal = new ClaimsPrincipal(identity);
        await HttpContext.SignInAsync(
            CookieAuthenticationDefaults.AuthenticationScheme,
            principal,
            new AuthenticationProperties { IsPersistent = true, ExpiresUtc = DateTimeOffset.UtcNow.AddHours(8) });

        return Ok(new { success = true, usuario = userInfo });
    }

    [HttpGet("estadisticas")]
    [AllowAnonymous]
    public async Task<IActionResult> GetEstadisticas()
    {
        var stats = await _geoDataService.ObtenerEstadisticasAsync();
        return Ok(stats);
    }

    [HttpGet("capas/manzanas")]
    [AllowAnonymous]
    [Produces("application/geo+json")]
    public async Task<IActionResult> GetManzanas([FromQuery] string? bbox)
    {
        var geojson = await _geoDataService.ObtenerManzanasGeoJsonAsync(bbox);
        return Content(geojson, "application/geo+json");
    }

    [HttpGet("capas/lotes")]
    [AllowAnonymous]
    [Produces("application/geo+json")]
    public async Task<IActionResult> GetLotes([FromQuery] string? bbox, [FromQuery] int limit = 3000)
    {
        var geojson = await _geoDataService.ObtenerLotesGeoJsonAsync(bbox, limit);
        return Content(geojson, "application/geo+json");
    }

    [HttpGet("capas/vias")]
    [AllowAnonymous]
    [Produces("application/geo+json")]
    public async Task<IActionResult> GetVias([FromQuery] string? bbox)
    {
        var geojson = await _geoDataService.ObtenerViasGeoJsonAsync(bbox);
        return Content(geojson, "application/geo+json");
    }

    [HttpGet("capas/codigosfijos")]
    [AllowAnonymous]
    [Produces("application/geo+json")]
    public async Task<IActionResult> GetCodigosFijos([FromQuery] string? bbox, [FromQuery] int limit = 6500)
    {
        var geojson = await _geoDataService.ObtenerCodigosFijosGeoJsonAsync(bbox, limit);
        return Content(geojson, "application/geo+json");
    }

    [HttpGet("busqueda")]
    [AllowAnonymous]
    public async Task<IActionResult> Buscar([FromQuery] string? texto, [FromQuery] string? uv, [FromQuery] string? mza, [FromQuery] string? lote, [FromQuery] string? tipoPredio = "TODOS")
    {
        var resultados = await _geoDataService.BuscarInmueblesAsync(texto, uv, mza, lote, tipoPredio);
        return Ok(resultados);
    }

    [HttpGet("filtros")]
    [AllowAnonymous]
    public async Task<IActionResult> GetFiltros([FromQuery] string? uv)
    {
        var filtros = await _geoDataService.ObtenerFiltrosDisponiblesAsync(uv);
        return Ok(filtros);
    }

    [HttpGet("detalle")]
    [AllowAnonymous]
    public async Task<IActionResult> Detalle([FromQuery] string capa, [FromQuery] int id)
    {
        var detalle = await _geoDataService.ObtenerDetalleEntidadAsync(capa, id);
        if (detalle == null) return NotFound(new { mensaje = "Entidad no encontrada" });
        return Ok(detalle);
    }

    [HttpPost("suministros/cambiar-estado")]
    [Authorize(Roles = "Administrador,Operador")]
    public async Task<IActionResult> CambiarEstado([FromBody] CambiarEstadoDto dto)
    {
        if (dto.CodFijo <= 0 || dto.NuevoEstado < 1 || dto.NuevoEstado > 5)
        {
            return BadRequest(new { success = false, mensaje = "Parámetros de estado o código inválidos." });
        }

        string usuario = User.Identity?.Name ?? "admin";
        bool exito = await _geoDataService.CambiarEstadoSuministroAsync(dto.CodFijo, dto.NuevoEstado, usuario, dto.Motivo);
        if (!exito)
        {
            return StatusCode(500, new { success = false, mensaje = "No se pudo actualizar el estado del suministro." });
        }

        string estadoDesc = dto.NuevoEstado switch {
            1 => "Normal",
            2 => "Para Corte",
            3 => "Cortado",
            4 => "Baja Parcial",
            5 => "Baja Total",
            _ => "Otro"
        };

        return Ok(new {
            success = true,
            exito = true,
            codFijo = dto.CodFijo,
            nuevoEstado = dto.NuevoEstado,
            estadoDesc,
            descripcionEstado = estadoDesc,
            mensaje = $"Estado actualizado con éxito a {estadoDesc}."
        });
    }

    [HttpGet("admin/usuarios")]
    [Authorize(Roles = "Administrador")]
    public async Task<IActionResult> GetUsuarios([FromServices] IConfiguration config)
    {
        using var conn = new Microsoft.Data.SqlClient.SqlConnection(
            config.GetConnectionString("DefaultConnection")
            ?? "Server=localhost;Database=VisorDatosSIG;Integrated Security=True;TrustServerCertificate=True;");
        await conn.OpenAsync();

        const string sqlUsuarios = @"
            SELECT u.IdUsuario, u.Login, u.Nombre, u.Activo, u.FechaRegistro,
                   STRING_AGG(r.NombreRol, ', ') AS RolesAsignados
            FROM dbo.Usuarios u
            LEFT JOIN dbo.UsuariosRoles ur ON ur.IdUsuario = u.IdUsuario
            LEFT JOIN dbo.Roles r ON r.IdRol = ur.IdRol
            GROUP BY u.IdUsuario, u.Login, u.Nombre, u.Activo, u.FechaRegistro
            ORDER BY u.IdUsuario;";

        var usuarios = await conn.QueryAsync<dynamic>(sqlUsuarios);
        return Ok(usuarios);
    }

    [HttpGet("admin/roles")]
    [Authorize(Roles = "Administrador")]
    public async Task<IActionResult> GetRoles([FromServices] IConfiguration config)
    {
        using var conn = new Microsoft.Data.SqlClient.SqlConnection(
            config.GetConnectionString("DefaultConnection")
            ?? "Server=localhost;Database=VisorDatosSIG;Integrated Security=True;TrustServerCertificate=True;");
        await conn.OpenAsync();

        const string sqlRoles = @"
            SELECT r.IdRol, r.NombreRol, r.Descripcion, r.Estado,
                   COUNT(ur.IdUsuario) AS CantidadUsuarios
            FROM dbo.Roles r
            LEFT JOIN dbo.UsuariosRoles ur ON ur.IdRol = r.IdRol
            GROUP BY r.IdRol, r.NombreRol, r.Descripcion, r.Estado
            ORDER BY r.IdRol;";

        var roles = await conn.QueryAsync<dynamic>(sqlRoles);
        return Ok(roles);
    }

    [HttpGet("admin/bitacora")]
    [Authorize(Roles = "Administrador")]
    public IActionResult GetBitacora()
    {
        string logPath = Path.Combine(Directory.GetCurrentDirectory(), "bitacora_migracion.txt");
        if (!System.IO.File.Exists(logPath))
        {
            logPath = Path.Combine(AppContext.BaseDirectory, "..", "..", "..", "..", "..", "bitacora_migracion.txt");
            logPath = Path.GetFullPath(logPath);
        }

        string rawLog = System.IO.File.Exists(logPath) ? System.IO.File.ReadAllText(logPath) : string.Empty;
        var entries = new List<object>();

        if (!string.IsNullOrEmpty(rawLog))
        {
            var lines = rawLog.Split(new[] { "\r\n", "\n" }, StringSplitOptions.RemoveEmptyEntries);
            foreach (var line in lines)
            {
                if (line.StartsWith("[") && line.Length > 10 && line[9] == ']')
                {
                    string time = line.Substring(1, 8);
                    string msg = line.Substring(11).Trim();
                    string tipo = msg.Contains("Advertencia", StringComparison.OrdinalIgnoreCase) ? "ADVERTENCIA" : "INFO";
                    if (msg.Contains("insertadas", StringComparison.OrdinalIgnoreCase) || 
                        msg.Contains("insertados", StringComparison.OrdinalIgnoreCase) || 
                        msg.Contains("concluida", StringComparison.OrdinalIgnoreCase)) tipo = "EXITO";
                    entries.Add(new { timestamp = time, tipo, mensaje = msg });
                }
            }
        }

        return Ok(entries);
    }

    [HttpGet("kpi/dashboard-general")]
    [AllowAnonymous]
    public async Task<IActionResult> GetDashboardGeneralKpis()
    {
        var kpis = await _routingService.ObtenerDashboardGeneralKpisAsync();
        return Ok(kpis);
    }

    [HttpPost("rutas/calcular")]
    [AllowAnonymous]
    public async Task<IActionResult> CalcularRutaOptima([FromBody] CalcularRutaRequestDto request)
    {
        var ruta = await _routingService.CalcularRutaOptimaAsync(request);
        return Ok(ruta);
    }

    [HttpPost("asignaciones/guardar")]
    [Authorize(Roles = "Administrador,Operador")]
    public async Task<IActionResult> GuardarAsignacion([FromBody] GuardarAsignacionRequestDto request)
    {
        try
        {
            int idAsignacion = await _routingService.GuardarAsignacionAsync(request);
            return Ok(new { success = true, idAsignacion, mensaje = $"Asignación #{idAsignacion} persistida exitosamente para el técnico {request.UsuarioTecnico}." });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { success = false, mensaje = ex.Message });
        }
    }

    [HttpGet("asignaciones/listar")]
    [AllowAnonymous]
    public async Task<IActionResult> ListarAsignaciones([FromQuery] string? usuario = null, [FromQuery] string? tipo = null, [FromQuery] string? estado = null)
    {
        var lista = await _routingService.ListarAsignacionesAsync(usuario, tipo, estado);
        return Ok(lista);
    }

    [HttpGet("asignaciones/{id:int}/detalle")]
    [AllowAnonymous]
    public async Task<IActionResult> GetDetalleAsignacion(int id)
    {
        var detalle = await _routingService.ObtenerDetalleAsignacionAsync(id);
        if (detalle == null) return NotFound(new { success = false, mensaje = "Asignación no encontrada." });
        return Ok(detalle);
    }

    [HttpPost("asignaciones/{id:int}/iniciar")]
    [AllowAnonymous]
    public async Task<IActionResult> IniciarAsignacion(int id)
    {
        bool ok = await _routingService.IniciarAsignacionAsync(id);
        if (!ok) return NotFound(new { success = false, mensaje = "No se encontró una asignación activa para iniciar." });
        return Ok(new { success = true, idAsignacion = id, estado = "En Curso", mensaje = $"Asignación #{id} marcada En Curso." });
    }

    [HttpPost("asignaciones/{id:int}/completar")]
    [AllowAnonymous]
    public async Task<IActionResult> CompletarAsignacion(int id, [FromBody] CompletarAsignacionRequestDto? dto = null)
    {
        bool ok = await _routingService.CompletarAsignacionAsync(id, dto?.Observacion);
        if (!ok) return NotFound(new { success = false, mensaje = "Asignación no encontrada." });
        return Ok(new { success = true, idAsignacion = id, estado = "Finalizado", mensaje = $"Asignación #{id} completada y sincronizada en el sistema." });
    }

    [HttpGet("asignaciones/pendientes")]
    [AllowAnonymous]
    public async Task<IActionResult> GetAsignacionesPendientes([FromQuery] string usuario = "", [FromQuery] string? tipo = "Corte", [FromQuery] int? idAsignacion = null)
    {
        var lista = await _routingService.ObtenerAsignacionesPendientesAsync(usuario, tipo ?? "Corte", idAsignacion);
        return Ok(lista);
    }

    [HttpGet("asignaciones/ruta-vial")]
    [AllowAnonymous]
    public async Task<IActionResult> GetRutaVialPendiente([FromQuery] string usuario = "", [FromQuery] string? tipo = "Corte", [FromQuery] int? idAsignacion = null)
    {
        var ruta = await _routingService.ObtenerRutaVialPendienteAsync(usuario, tipo ?? "Corte", idAsignacion);
        return Ok(ruta);
    }

    [HttpGet("monitoreo/recorrido")]
    [AllowAnonymous]
    public async Task<IActionResult> GetMonitoreoRecorrido([FromQuery] string? fecha, [FromQuery] string? trabajador, [FromQuery] string? actividad, [FromQuery] int? idAsignacion = null)
    {
        var monitoreo = await _routingService.ObtenerMonitoreoPersonalAsync(fecha, trabajador, actividad, idAsignacion);
        return Ok(monitoreo);
    }

    [HttpPost("monitoreo/posicion")]
    [AllowAnonymous]
    public async Task<IActionResult> RegistrarPosicionGps([FromBody] TelemetriaGpsInputDto input)
    {
        bool ok = await _routingService.RegistrarPosicionGpsAsync(
            input.Usuario, input.Latitud, input.Longitud, input.Velocidad, input.Rumbo, input.Precision, input.Estado, input.IdAsignacion);
        return Ok(new { success = ok });
    }

    [HttpPost("ordenes/ejecutar")]
    [AllowAnonymous]
    public async Task<IActionResult> EjecutarOrdenEnCampo([FromBody] RegistrarEjecucionOrdenDto dto)
    {
        try
        {
            bool ok = await _routingService.EjecutarOrdenEnCampoAsync(dto);
            if (ok)
            {
                return Ok(new { success = true, mensaje = $"Orden del suministro {dto.CodFijo} registrada como '{dto.EstadoOrden}' exitosamente." });
            }
            return BadRequest(new { success = false, mensaje = "No se encontró una orden pendiente válida para registrar la ejecución." });
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(new { success = false, mensaje = ex.Message });
        }
    }
}

public class TelemetriaGpsInputDto
{
    public string Usuario { get; set; } = string.Empty;
    public double Latitud { get; set; }
    public double Longitud { get; set; }
    public double Velocidad { get; set; }
    public double Rumbo { get; set; }
    public double Precision { get; set; } = 4.0;
    public string? Estado { get; set; }
    public int? IdAsignacion { get; set; }
}

public class CambiarEstadoDto
{
    public int CodFijo { get; set; }
    public byte NuevoEstado { get; set; }
    public string? Motivo { get; set; }
}

