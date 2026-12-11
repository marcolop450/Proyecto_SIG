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
        ViewBag.Tecnicos = await _routingService.ObtenerTecnicosActivosAsync();
        return View();
    }

    [HttpGet]
    [Route("Asignaciones/Reconexiones")]
    [Route("AsigReconexion.aspx")]
    public async Task<IActionResult> Reconexiones()
    {
        ViewBag.Tecnicos = await _routingService.ObtenerTecnicosActivosAsync();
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
