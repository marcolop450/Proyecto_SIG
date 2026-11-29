using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VisorDatosSIG.Application.Interfaces;

namespace VisorDatosSIG.Web.Controllers;

[Authorize]
public class MonitoreoController : Controller
{
    private readonly IDijkstraRoutingService _routingService;

    public MonitoreoController(IDijkstraRoutingService routingService)
    {
        _routingService = routingService;
    }

    [HttpGet]
    [Route("Monitoreo/Personal")]
    [Route("MonitoreoPersonal.aspx")]
    [Route("MoniCortes.aspx")]
    [Route("MoniReconexion.aspx")]
    public async Task<IActionResult> Personal(string? fecha = "2026-09-26", string? trabajador = "Pedro", string? actividad = "Corte")
    {
        ViewBag.Fecha = fecha ?? "2026-09-26";
        ViewBag.Trabajador = trabajador ?? "Pedro";
        ViewBag.Actividad = actividad ?? "Corte";
        var tecnicos = await _routingService.ObtenerTecnicosActivosAsync();
        if (!tecnicos.Contains("Todos")) tecnicos.Add("Todos");
        ViewBag.Trabajadores = tecnicos;

        var monitoreo = await _routingService.ObtenerMonitoreoPersonalAsync(fecha, trabajador, actividad);
        return View(monitoreo);
    }
}
