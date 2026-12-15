import 'dart:async';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../models/inmueble.dart';
import '../services/api_service.dart';
import 'map_screen.dart';

class SearchScreen extends StatefulWidget {
  final String initialTipoPredio;
  final String? initialQuery;

  const SearchScreen({
    super.key,
    this.initialTipoPredio = 'TODOS',
    this.initialQuery,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  late String _tipoPredio;
  List<Inmueble> _resultados = [];
  bool _loading = false;
  int _searchSeq = 0;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _tipoPredio = widget.initialTipoPredio;
    if (widget.initialQuery != null) {
      _searchController.text = widget.initialQuery!;
    }
    ApiService.dataVersion.addListener(_onExternalDataChanged);
    _ejecutarBusqueda();
  }

  void _onExternalDataChanged() {
    if (mounted) _ejecutarBusqueda();
  }

  @override
  void dispose() {
    ApiService.dataVersion.removeListener(_onExternalDataChanged);
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _ejecutarBusqueda() async {
    final int reqId = ++_searchSeq;
    setState(() => _loading = true);
    final items = await ApiService.buscarInmuebles(
      texto: _searchController.text.trim(),
      tipoPredio: _tipoPredio,
    );
    if (mounted && reqId == _searchSeq) {
      setState(() {
        _resultados = items;
        _loading = false;
      });
    }
  }

  void _mostrarFichaDetallada(Inmueble item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (bottomSheetCtx, setSheetState) {
            final isAdmin = ApiService.isAdmin;
            final isOperador = ApiService.isOperador;
            final canModify = isAdmin || isOperador;

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(bottomSheetCtx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Barra superior indicadora
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCD8CC),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Encabezado de Ficha
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.tieneSuministro
                                    ? 'CÓDIGO FIJO: ${item.codFijo}'
                                    : 'PREDIO CATASTRAL: LOTE ${item.lote}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2C2D2A),
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.tieneSuministro
                                    ? 'Padrón de Suministro de Agua'
                                    : 'Lote Catastral Urbano (Sin Medidor)',
                                style: const TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                              ),
                            ],
                          ),
                        ),
                        _buildEstadoBadge(item.estado, item.estadoDesc, item.tieneSuministro),
                      ],
                    ),

                    const Divider(height: 20),

                    // Datos Catastrales
                    const Text(
                      'Ubicación Catastral',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2E4636)),
                    ),
                    const SizedBox(height: 6),
                    _buildRowFicha('Unidad Vecinal (UV):', item.uv),
                    _buildRowFicha('Manzana (MZA):', item.mza),
                    _buildRowFicha('Número de Lote:', item.lote),
                    _buildRowFicha('Titular Registrado:', item.nombre),

                    const SizedBox(height: 12),

                    // Datos de Suministro
                    const Text(
                      'Estado Operativo de Suministro',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2E4636)),
                    ),
                    const SizedBox(height: 6),
                    _buildRowFicha('Código de Abonado:', item.codFijo != null ? '${item.codFijo}' : 'No asignado'),
                    _buildRowFicha('Condición Actual:', item.estadoDesc),
                    if (item.fechaCambioEstado != null)
                      _buildRowFicha('Último Cambio:', item.fechaCambioEstado!),

                    const SizedBox(height: 12),

                    // Coordenadas
                    const Text(
                      'Georreferenciación (SRID 4326)',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2E4636)),
                    ),
                    const SizedBox(height: 6),
                    _buildRowFicha(
                      'Latitud / Longitud:',
                      item.latitud != null && item.longitud != null
                          ? '${item.latitud!.toStringAsFixed(6)}, ${item.longitud!.toStringAsFixed(6)}'
                          : 'Sin coordenadas asignadas',
                    ),

                    const SizedBox(height: 16),

                    // Banner de RBAC para rol Consultor
                    if (!canModify) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFFFF),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFDCD8CC)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.lock_outline, size: 16, color: Color(0xFF4F524C)),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Modo Consulta (Solo Lectura): Su perfil no tiene autorización para modificar estados de suministro.',
                                style: TextStyle(fontSize: 11, color: Color(0xFF4F524C)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Botones de Acción
                    Row(
                      children: [
                        if (item.latitud != null && item.longitud != null)
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.pop(ctx);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => MapScreen(
                                      targetLocation: LatLng(item.latitud!, item.longitud!),
                                      selectedInmueble: item,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.pin_drop, size: 16),
                              label: const Text('Ver en Mapa'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2E4636),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                              ),
                            ),
                          ),
                        if (canModify && item.tieneSuministro && item.codFijo != null) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _abrirDialogoCambioEstado(item, () {
                                setSheetState(() {});
                                _ejecutarBusqueda();
                              }),
                              icon: const Icon(Icons.edit_note, size: 16),
                              label: const Text('Actualizar Estado'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF1F382B),
                                side: const BorderSide(color: Color(0xFF1F382B)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _abrirDialogoCambioEstado(Inmueble item, VoidCallback onUpdated) {
    int nuevoEstado = item.estado == 1 ? 2 : (item.estado == 2 ? 3 : 1);
    final motivoCtrl = TextEditingController(text: 'Actualización en campo desde app móvil');
    bool procesando = false;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (dCtx, setDState) {
            return AlertDialog(
              title: Text(
                'Cambiar Estado: Cód. ${item.codFijo}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Seleccione el nuevo estado del suministro:', style: TextStyle(fontSize: 12)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      initialValue: nuevoEstado,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('Normal (Activo)')),
                        DropdownMenuItem(value: 2, child: Text('Para Corte (Mora)')),
                        DropdownMenuItem(value: 3, child: Text('Cortado (Suspendido)')),
                        DropdownMenuItem(value: 4, child: Text('Baja Parcial')),
                        DropdownMenuItem(value: 5, child: Text('Baja Total')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDState(() => nuevoEstado = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: motivoCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Motivo / Observación',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: procesando ? null : () => Navigator.pop(dialogCtx),
                  child: const Text('Cancelar', style: TextStyle(color: Color(0xFF6B6E67))),
                ),
                ElevatedButton(
                  onPressed: procesando
                      ? null
                      : () async {
                          final messenger = ScaffoldMessenger.of(context);
                          setDState(() => procesando = true);
                          final exito = await ApiService.cambiarEstadoSuministro(
                            codFijo: item.codFijo!,
                            nuevoEstado: nuevoEstado,
                            motivo: motivoCtrl.text.trim(),
                          );
                          if (!dialogCtx.mounted) return;
                          Navigator.pop(dialogCtx);
                          if (exito) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text('Estado de suministro Cód. ${item.codFijo} actualizado con éxito.'),
                                backgroundColor: const Color(0xFF2E4636),
                              ),
                            );
                            onUpdated();
                          } else {
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Error al actualizar el estado del suministro.'),
                                backgroundColor: Color(0xFFB84A39),
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E4636),
                    foregroundColor: Colors.white,
                  ),
                  child: procesando
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildRowFicha(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF6B6E67))),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF2C2D2A)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEstadoBadge(int estado, String desc, bool tieneSuministro) {
    Color bg;
    Color fg;

    if (!tieneSuministro) {
      bg = const Color(0xFFE5E7EB);
      fg = const Color(0xFF4B5563);
    } else {
      switch (estado) {
        case 1:
          bg = const Color(0xFFD1FAE5);
          fg = const Color(0xFF065F46);
          break;
        case 2:
          bg = const Color(0xFFFEF3C7);
          fg = const Color(0xFF92400E);
          break;
        case 3:
          bg = const Color(0xFFFEE2E2);
          fg = const Color(0xFF991B1B);
          break;
        default:
          bg = const Color(0xFFE5E7EB);
          fg = const Color(0xFF374151);
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
      child: Text(
        desc,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      appBar: AppBar(
        title: const Text('Consultas Temáticas'),
        backgroundColor: const Color(0xFF2E4636),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Barra de Búsqueda y Filtros
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Buscar por Cód. Fijo, Titular, UV, Manzana o Lote...',
                    hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF8C9086)),
                    prefixIcon: IconButton(
                      icon: const Icon(Icons.search, size: 20, color: Color(0xFF2E4636)),
                      tooltip: 'Buscar',
                      onPressed: _ejecutarBusqueda,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _debounce?.cancel();
                              _searchController.clear();
                              _ejecutarBusqueda();
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  style: const TextStyle(fontSize: 13),
                  onChanged: (_) {
                    setState(() {});
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 380), _ejecutarBusqueda);
                  },
                  onSubmitted: (_) {
                    _debounce?.cancel();
                    _ejecutarBusqueda();
                  },
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildChip('TODOS', 'Todos los Predios'),
                      const SizedBox(width: 6),
                      _buildChip('CON_SUMINISTRO', 'Con Medidor'),
                      const SizedBox(width: 6),
                      _buildChip('SIN_SUMINISTRO', 'Terrenos Baldíos'),
                      const SizedBox(width: 6),
                      _buildChip('PARA_CORTE', 'Para Corte'),
                      const SizedBox(width: 6),
                      _buildChip('CORTADO', 'Cortados'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Contador de Registros
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: const Color(0xFFF5F3EC),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Mostrando ${_resultados.length} predios registrados',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF5B6154)),
                ),
                if (_loading)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2E4636)),
                  ),
              ],
            ),
          ),

          // Lista de Inmuebles
          Expanded(
            child: _resultados.isEmpty && !_loading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Text(
                        'No se encontraron inmuebles con los criterios seleccionados.\nPruebe buscando por UV, Manzana, Lote o Cód. Fijo.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF6B6E67), fontSize: 13, height: 1.4),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    itemCount: _resultados.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 6),
                    itemBuilder: (ctx, idx) {
                      final item = _resultados[idx];
                      final tieneMedidor = item.tieneSuministro;

                      return Card(
                        elevation: 0,
                        margin: EdgeInsets.zero,
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                          side: const BorderSide(color: Color(0xFFE5E2D8)),
                        ),
                        child: InkWell(
                          onTap: () => _mostrarFichaDetallada(item),
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Icono Distintivo: Medidor vs Lote Baldío
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: tieneMedidor
                                        ? const Color(0xFF2E4636).withValues(alpha: 0.1)
                                        : const Color(0xFF6B7280).withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Icon(
                                    tieneMedidor ? Icons.water_drop_outlined : Icons.crop_landscape,
                                    size: 20,
                                    color: tieneMedidor ? const Color(0xFF2E4636) : const Color(0xFF6B7280),
                                  ),
                                ),
                                const SizedBox(width: 12),

                                // Información Principal
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tieneMedidor
                                            ? 'Cód. ${item.codFijo} · ${item.nombre}'
                                            : 'Lote Catastral ${item.lote}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: Color(0xFF2C2D2A),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'UV: ${item.uv} · Manzana: ${item.mza} · Lote: ${item.lote}',
                                        style: const TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 8),

                                // Badge de Estado
                                _buildEstadoBadge(item.estado, item.estadoDesc, tieneMedidor),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String val, String label) {
    final selected = _tipoPredio == val;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          color: selected ? Colors.white : const Color(0xFF2C2D2A),
        ),
      ),
      selected: selected,
      selectedColor: const Color(0xFF2E4636),
      backgroundColor: const Color(0xFFF5F3EC),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(color: selected ? const Color(0xFF2E4636) : const Color(0xFFDCD8CC)),
      ),
      onSelected: (s) {
        if (s) {
          setState(() => _tipoPredio = val);
          _ejecutarBusqueda();
        }
      },
    );
  }
}
