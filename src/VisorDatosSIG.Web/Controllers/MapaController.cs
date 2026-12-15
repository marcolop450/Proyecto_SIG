using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VisorDatosSIG.Application.Interfaces;

namespace VisorDatosSIG.Web.Controllers;

[Authorize]
public class MapaController : Controller
{
    private readonly IGeoDataService _geoDataService;

    public MapaController(IGeoDataService geoDataService)
    {
        _geoDataService = geoDataService;
    }

    [HttpGet]
    public async Task<IActionResult> Index(string? texto, string? uv, string? mza, string? lote, string? modo)
    {
        ViewBag.Texto = texto;
        ViewBag.UV = uv;
        ViewBag.Mza = mza;
        ViewBag.Lote = lote;
        ViewBag.ModoInicial = string.Equals(modo, "3d", StringComparison.OrdinalIgnoreCase) ? "3D" : "2D";

        var filtros = await _geoDataService.ObtenerFiltrosDisponiblesAsync(uv);
        ViewBag.ListaUV = filtros.ListaUV;
        ViewBag.ListaMZA = filtros.ListaMZA;
        ViewBag.ListaLotes = filtros.ListaLotes;

        return View();
    }

    [HttpGet]
    [AllowAnonymous]
    public IActionResult Embed3D(int estado = 0, string? usuario = null, string? tipo = null, int? idAsignacion = null, double? lat = null, double? lon = null, int? codFijo = null)
    {
        Response.Headers.Remove("X-Frame-Options");
        ViewBag.EstadoFiltro = estado;
        ViewBag.Usuario = usuario ?? "";
        ViewBag.Tipo = tipo ?? "Corte";
        ViewBag.IdAsignacion = idAsignacion;
        ViewBag.Lat = lat;
        ViewBag.Lon = lon;
        ViewBag.CodFijo = codFijo;
        return View();
    }
}
