using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VisorDatosSIG.Application.Interfaces;

namespace VisorDatosSIG.Web.Controllers;

[Authorize]
public class EjecucionController : Controller
{
    private readonly IDijkstraRoutingService _routingService;

    public EjecucionController(IDijkstraRoutingService routingService)
    {
        _routingService = routingService;
    }

    [HttpGet]
    [Route("Ejecucion/Cortes")]
    [Route("EjeCortes.aspx")]
    public async Task<IActionResult> Cortes(string? usuario = "Pedro")
    {
        ViewBag.Usuario = usuario ?? "Pedro";
        var pendientes = await _routingService.ObtenerAsignacionesPendientesAsync(usuario ?? "Pedro", "Corte");
        return View(pendientes);
    }

    [HttpGet]
    [Route("Ejecucion/Reconexiones")]
    [Route("EjeReconexion.aspx")]
    public async Task<IActionResult> Reconexiones(string? usuario = "Pedro")
    {
        ViewBag.Usuario = usuario ?? "Pedro";
        var pendientes = await _routingService.ObtenerAsignacionesPendientesAsync(usuario ?? "Pedro", "Reconexion");
        return View(pendientes);
    }
}
