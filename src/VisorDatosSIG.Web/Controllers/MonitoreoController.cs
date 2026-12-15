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
    public async Task<IActionResult> Personal(string? fecha = null, string? trabajador = null, string? actividad = "Todas", int? idAsignacion = null)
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
            targetActividad = !string.IsNullOrWhiteSpace(actividad) ? actividad : "Todas";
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

            targetTrabajador = (!string.IsNullOrWhiteSpace(trabajador) && tecnicos.Contains(trabajador))
                ? trabajador
                : tecnicos[0];

            ViewBag.Trabajadores = tecnicos;
        }

        string? tipoFiltroAsig = targetActividad.Equals("Todas", StringComparison.OrdinalIgnoreCase)
            ? null
            : (targetActividad.StartsWith("Recon", StringComparison.OrdinalIgnoreCase) ? "Reconexion" : "Corte");

        var asignacionesTecnico = await _routingService.ListarAsignacionesAsync(targetTrabajador, tipoFiltroAsig);
        int? targetAsigId = idAsignacion.HasValue && asignacionesTecnico.Any(a => a.IdAsignacion == idAsignacion.Value)
            ? idAsignacion.Value
            : asignacionesTecnico.FirstOrDefault()?.IdAsignacion;

        var fechasDisponibles = await _routingService.ObtenerFechasConTelemetriaAsync(targetTrabajador, targetActividad);
        string fechaResuelta = !string.IsNullOrWhiteSpace(fecha)
            ? fecha
            : (fechasDisponibles.FirstOrDefault() ?? DateTime.Today.ToString("yyyy-MM-dd"));

        if (!string.IsNullOrWhiteSpace(fecha) && fechasDisponibles.Count > 0 && !fechasDisponibles.Contains(fecha))
        {
            var check = await _routingService.ObtenerMonitoreoPersonalAsync(fecha, targetTrabajador, targetActividad, targetAsigId);
            if (check.TotalPosiciones == 0)
            {
                fechaResuelta = fechasDisponibles[0];
            }
        }

        ViewBag.EsPlanificador = esPlanificador;
        ViewBag.Fecha = fechaResuelta;
        ViewBag.Trabajador = targetTrabajador;
        ViewBag.Actividad = targetActividad;
        ViewBag.FechasDisponibles = fechasDisponibles;
        ViewBag.AsignacionesTecnico = asignacionesTecnico;
        ViewBag.IdAsignacionSeleccionada = targetAsigId;

        var monitoreo = await _routingService.ObtenerMonitoreoPersonalAsync(fechaResuelta, targetTrabajador, targetActividad, targetAsigId);
        return View(monitoreo);
    }
}
