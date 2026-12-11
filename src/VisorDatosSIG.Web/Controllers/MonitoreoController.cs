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
        string targetActividad;
        string targetTrabajador;

        if (!esPlanificador)
        {
            targetTrabajador = User.Identity?.Name ?? "Pedro";
            targetActividad = User.IsInRole("Cortador") ? "Corte" : "Reconexión";
            ViewBag.Trabajadores = new List<string> { targetTrabajador };
        }
        else
        {
            targetActividad = !string.IsNullOrWhiteSpace(actividad) ? actividad : "Corte";
            bool esCorte = targetActividad.Equals("Corte", StringComparison.OrdinalIgnoreCase);
            bool esReconexion = targetActividad.StartsWith("Recon", StringComparison.OrdinalIgnoreCase);

            List<string> tecnicos = esCorte
                ? await _routingService.ObtenerTecnicosPorRolAsync("Cortador")
                : (esReconexion
                    ? await _routingService.ObtenerTecnicosPorRolAsync("Reconexion", "Lecturador")
                    : await _routingService.ObtenerTecnicosPorRolAsync("Cortador", "Reconexion", "Lecturador"));

            if (tecnicos.Count == 0)
            {
                tecnicos.Add(esReconexion ? "Juan" : "Pedro");
            }
            if (!tecnicos.Contains("Todos"))
            {
                tecnicos.Add("Todos");
            }

            targetTrabajador = (!string.IsNullOrWhiteSpace(trabajador) && tecnicos.Contains(trabajador))
                ? trabajador
                : tecnicos[0];

            ViewBag.Trabajadores = tecnicos;
        }

        ViewBag.EsPlanificador = esPlanificador;
        ViewBag.Fecha = fecha ?? "2026-09-26";
        ViewBag.Trabajador = targetTrabajador;
        ViewBag.Actividad = targetActividad;

        var monitoreo = await _routingService.ObtenerMonitoreoPersonalAsync(fecha, targetTrabajador, targetActividad);
        return View(monitoreo);
    }
}
