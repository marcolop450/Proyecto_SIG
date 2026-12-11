using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VisorDatosSIG.Application.Interfaces;

namespace VisorDatosSIG.Web.Controllers;

[Authorize(Roles = "Administrador,Operador")]
public class AsignacionesController : Controller
{
    private readonly IDijkstraRoutingService _routingService;

    public AsignacionesController(IDijkstraRoutingService routingService)
    {
        _routingService = routingService;
    }

    [HttpGet]
    [Route("Asignaciones/Cortes")]
    [Route("AsigCortes.aspx")]
    public async Task<IActionResult> Cortes()
    {
        var cortadores = await _routingService.ObtenerTecnicosPorRolAsync("Cortador");
        ViewBag.Tecnicos = cortadores.Count > 0 ? cortadores : new List<string> { "carlos.mendez" };
        return View();
    }

    [HttpGet]
    [Route("Asignaciones/Reconexiones")]
    [Route("AsigReconexion.aspx")]
    public async Task<IActionResult> Reconexiones()
    {
        var reconectadores = await _routingService.ObtenerTecnicosPorRolAsync("Reconexion", "Lecturador");
        ViewBag.Tecnicos = reconectadores.Count > 0 ? reconectadores : new List<string> { "sofia.vargas" };
        return View();
    }

    [HttpGet]
    [Route("Asignaciones/Lecturacion")]
    public IActionResult Lecturacion()
    {
        ViewBag.Tipo = "Lecturación";
        return RedirectToAction("Cortes");
    }

    [HttpGet]
    [Route("Asignaciones/OrdenTrabajo")]
    public IActionResult OrdenTrabajo()
    {
        ViewBag.Tipo = "Orden de Trabajo";
        return RedirectToAction("Cortes");
    }
}
