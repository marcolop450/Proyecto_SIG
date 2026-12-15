using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VisorDatosSIG.Application.DTOs;
using VisorDatosSIG.Application.Interfaces;

namespace VisorDatosSIG.Web.Controllers;

[Authorize(Roles = "Administrador,Operador,Cortador,Reconexion,Lecturador")]
public class EjecucionController : Controller
{
    private readonly IDijkstraRoutingService _routingService;

    public EjecucionController(IDijkstraRoutingService routingService)
    {
        _routingService = routingService;
    }

    [HttpGet]
    [Authorize(Roles = "Administrador,Operador,Cortador")]
    [Route("Ejecucion/Cortes")]
    [Route("EjeCortes.aspx")]
    public Task<IActionResult> Cortes(string? usuario = null, int? idAsignacion = null)
        => CargarVistaEjecucionAsync("Corte", usuario, idAsignacion, "Cortador");

    [HttpGet]
    [Authorize(Roles = "Administrador,Operador,Reconexion,Lecturador")]
    [Route("Ejecucion/Reconexiones")]
    [Route("EjeReconexion.aspx")]
    public Task<IActionResult> Reconexiones(string? usuario = null, int? idAsignacion = null)
        => CargarVistaEjecucionAsync("Reconexion", usuario, idAsignacion, "Reconexion", "Lecturador");

    private async Task<IActionResult> CargarVistaEjecucionAsync(
        string tipoActividad,
        string? usuario,
        int? idAsignacion,
        params string[] rolesTecnico)
    {
        bool esPlanificador = User.IsInRole("Administrador") || User.IsInRole("Operador");
        var tecnicos = esPlanificador
            ? await _routingService.ObtenerTecnicosPorRolAsync(rolesTecnico)
            : new List<string>();
        if (esPlanificador && tecnicos.Count == 0)
        {
            tecnicos.Add(tipoActividad == "Reconexion" ? "Juan" : "Pedro");
        }

        string currentUser = User.Identity?.Name ?? (tipoActividad == "Reconexion" ? "Juan" : "Pedro");
        string? filtroUsuario = esPlanificador
            ? (!string.IsNullOrWhiteSpace(usuario) && !usuario.Equals("Todos", StringComparison.OrdinalIgnoreCase) ? usuario : null)
            : currentUser;

        var asignaciones = await _routingService.ListarAsignacionesAsync(filtroUsuario, tipoActividad);

        AsignacionDetalleDto? detalle = null;
        if (asignaciones.Count > 0)
        {
            int targetId = idAsignacion.HasValue && asignaciones.Any(a => a.IdAsignacion == idAsignacion.Value)
                ? idAsignacion.Value
                : asignaciones[0].IdAsignacion;
            detalle = await _routingService.ObtenerDetalleAsignacionAsync(targetId);
        }

        ViewBag.EsPlanificador = esPlanificador;
        ViewBag.UsuarioSeleccionado = filtroUsuario ?? "Todos";
        ViewBag.Tecnicos = tecnicos;
        ViewBag.TipoActividad = tipoActividad;
        ViewBag.Asignaciones = asignaciones;
        ViewBag.DetalleSeleccionado = detalle;

        return View(detalle?.Puntos ?? new List<PuntoRutaDto>());
    }
}
