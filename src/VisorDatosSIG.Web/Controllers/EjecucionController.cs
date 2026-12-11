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
        var tecnicos = esPlanificador
            ? await _routingService.ObtenerTecnicosPorRolAsync("Cortador")
            : new List<string>();
        if (esPlanificador && tecnicos.Count == 0) tecnicos.Add("carlos.mendez");

        string targetUser = esPlanificador
            ? (!string.IsNullOrWhiteSpace(usuario) && tecnicos.Contains(usuario) ? usuario : tecnicos[0])
            : (User.Identity?.Name ?? "carlos.mendez");

        ViewBag.EsPlanificador = esPlanificador;
        ViewBag.Usuario = targetUser;
        ViewBag.Tecnicos = esPlanificador ? tecnicos : new List<string> { targetUser };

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
        var tecnicos = esPlanificador
            ? await _routingService.ObtenerTecnicosPorRolAsync("Reconexion", "Lecturador")
            : new List<string>();
        if (esPlanificador && tecnicos.Count == 0) tecnicos.Add("sofia.vargas");

        string targetUser = esPlanificador
            ? (!string.IsNullOrWhiteSpace(usuario) && tecnicos.Contains(usuario) ? usuario : tecnicos[0])
            : (User.Identity?.Name ?? "Juan");

        ViewBag.EsPlanificador = esPlanificador;
        ViewBag.Usuario = targetUser;
        ViewBag.Tecnicos = esPlanificador ? tecnicos : new List<string> { targetUser };

        var pendientes = await _routingService.ObtenerAsignacionesPendientesAsync(targetUser, "Reconexion");
        return View(pendientes);
    }
}
