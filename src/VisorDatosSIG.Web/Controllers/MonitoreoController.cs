using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VisorDatosSIG.Application.Interfaces;

namespace VisorDatosSIG.Web.Controllers;

[Authorize(Roles = "Administrador,Operador,Cortador,Reconexion,Lecturador")]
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
    public async Task<IActionResult> Personal(string? fecha = "2026-09-26", string? trabajador = null, string? actividad = "Corte")
    {
        bool esPlanificador = User.IsInRole("Administrador") || User.IsInRole("Operador");
        string targetTrabajador = esPlanificador
            ? (!string.IsNullOrWhiteSpace(trabajador) ? trabajador : "Pedro")
            : (User.Identity?.Name ?? "Pedro");

        ViewBag.EsPlanificador = esPlanificador;
        ViewBag.Fecha = fecha ?? "2026-09-26";
        ViewBag.Trabajador = targetTrabajador;
        ViewBag.Actividad = actividad ?? "Corte";

        if (esPlanificador)
        {
            var tecnicos = await _routingService.ObtenerTecnicosActivosAsync();
            if (!tecnicos.Contains("Todos")) tecnicos.Add("Todos");
            ViewBag.Trabajadores = tecnicos;
        }
        else
        {
            ViewBag.Trabajadores = new List<string> { targetTrabajador };
        }

        var monitoreo = await _routingService.ObtenerMonitoreoPersonalAsync(fecha, targetTrabajador, actividad);
        return View(monitoreo);
    }
}
