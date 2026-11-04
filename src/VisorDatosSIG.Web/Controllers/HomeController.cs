using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VisorDatosSIG.Application.Interfaces;

namespace VisorDatosSIG.Web.Controllers;

public class HomeController : Controller
{
    private readonly IGeoDataService _geoDataService;

    public HomeController(IGeoDataService geoDataService)
    {
        _geoDataService = geoDataService;
    }

    [HttpGet]
    [AllowAnonymous]
    public async Task<IActionResult> Index()
    {
        var stats = await _geoDataService.ObtenerEstadisticasAsync();
        if (User.Identity?.IsAuthenticated == true)
        {
            return View("Index", stats);
        }
        return View("Landing", stats);
    }

    [HttpGet]
    [AllowAnonymous]
    public async Task<IActionResult> Landing()
    {
        var stats = await _geoDataService.ObtenerEstadisticasAsync();
        return View("Landing", stats);
    }

    [HttpGet]
    [Authorize]
    public async Task<IActionResult> Dashboard()
    {
        var stats = await _geoDataService.ObtenerEstadisticasAsync();
        return View("Index", stats);
    }

    [HttpGet]
    public IActionResult Manual()
    {
        return View();
    }

    [HttpGet]
    public IActionResult AcercaDe()
    {
        return View();
    }
}

