using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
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
    public async Task<IActionResult> Cortes(string? usuario = null)
    {
        bool esPlanificador = User.IsInRole("Administrador") || User.IsInRole("Operador");
        string targetUser = esPlanificador
            ? (!string.IsNullOrWhiteSpace(usuario) ? usuario : "Pedro")
            : (User.Identity?.Name ?? "Pedro");

        ViewBag.EsPlanificador = esPlanificador;
        ViewBag.Usuario = targetUser;
        ViewBag.Tecnicos = esPlanificador
            ? await _routingService.ObtenerTecnicosActivosAsync()
            : new List<string> { targetUser };

        var pendientes = await _routingService.ObtenerAsignacionesPendientesAsync(targetUser, "Corte");
        return View(pendientes);
    }

    [HttpGet]
    [Authorize(Roles = "Administrador,Operador,Reconexion,Lecturador")]
    [Route("Ejecucion/Reconexiones")]
    [Route("EjeReconexion.aspx")]
    public async Task<IActionResult> Reconexiones(string? usuario = null)
    {
        bool esPlanificador = User.IsInRole("Administrador") || User.IsInRole("Operador");
        string targetUser = esPlanificador
            ? (!string.IsNullOrWhiteSpace(usuario) ? usuario : "Juan")
            : (User.Identity?.Name ?? "Juan");

        ViewBag.EsPlanificador = esPlanificador;
        ViewBag.Usuario = targetUser;
        ViewBag.Tecnicos = esPlanificador
            ? await _routingService.ObtenerTecnicosActivosAsync()
            : new List<string> { targetUser };

        var pendientes = await _routingService.ObtenerAsignacionesPendientesAsync(targetUser, "Reconexion");
        return View(pendientes);
    }
}
