using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VisorDatosSIG.Application.Interfaces;

namespace VisorDatosSIG.Web.Controllers;

[Authorize]
public class Mapa3DController : Controller
{
    private readonly IGeoDataService _geoDataService;

    public Mapa3DController(IGeoDataService geoDataService)
    {
        _geoDataService = geoDataService;
    }

    [HttpGet]
    [Route("Mapa3D")]
    [Route("Mapa3D/Index")]
    [Route("Mapa3D.aspx")]
    public async Task<IActionResult> Index(string? texto, string? uv, string? mza, string? lote)
    {
        ViewBag.Texto = texto;
        ViewBag.UV = uv;
        ViewBag.Mza = mza;
        ViewBag.Lote = lote;
        ViewBag.ModoInicial = "3D";

        var filtros = await _geoDataService.ObtenerFiltrosDisponiblesAsync(uv);
        ViewBag.ListaMZA = filtros.ListaMZA;
        ViewBag.ListaLotes = filtros.ListaLotes;
        ViewBag.ListaUV = filtros.ListaUV;
        return View("~/Views/Mapa/Index.cshtml");
    }
}
