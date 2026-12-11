using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VisorDatosSIG.Application.Interfaces;

namespace VisorDatosSIG.Web.Controllers;

[Authorize]
public class DashboardController : Controller
{
    private readonly IDijkstraRoutingService _routingService;
    private readonly IGeoDataService _geoDataService;

    public DashboardController(IDijkstraRoutingService routingService, IGeoDataService geoDataService)
    {
        _routingService = routingService;
        _geoDataService = geoDataService;
    }

    [HttpGet]
    [Route("Dashboard/General")]
    [Route("DashboradGeneral.aspx")]
    public async Task<IActionResult> General()
    {
        var kpis = await _routingService.ObtenerDashboardGeneralKpisAsync();
        return View(kpis);
    }

    [HttpGet]
    [Authorize(Roles = "Administrador,Operador")]
    [Route("Dashboard/Tecnico")]
    public async Task<IActionResult> Tecnico()
    {
        var stats = await _geoDataService.ObtenerEstadisticasAsync();
        return View(stats);
    }
}
