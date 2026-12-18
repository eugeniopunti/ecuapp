import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:ditredi/ditredi.dart';
import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vector;

import '../../../../core/models/calibration_map.dart';
import '../../domain/models/map_models.dart';

class MapWorkbenchCard extends StatefulWidget {
  const MapWorkbenchCard({
    super.key,
    required this.map,
    required this.currentRpm,
    required this.currentMap,
    required this.onMapChanged,
    this.isFocusMode = false,
    this.onStateChanged,
  });

  final CalibrationMap map;
  final double currentRpm;
  final double currentMap;
  final ValueChanged<CalibrationMap> onMapChanged;
  final bool isFocusMode;
  final VoidCallback? onStateChanged;

  @override
  State<MapWorkbenchCard> createState() => _MapWorkbenchCardState();
}

class _MapWorkbenchCardState extends State<MapWorkbenchCard> {
  bool _show3d = false;
  MapCell? _anchor;
  MapCell? _focus;
  final ScrollController _horizontalController = ScrollController();
  final ScrollController _verticalController = ScrollController();
  static const double _defaultYaw = -0.35;
  static const double _defaultPitch = 0.9;
  late CalibrationMap _map;
  double _yaw = _defaultYaw;
  double _pitch = _defaultPitch;
  int _viewResetRevision = 0;

  @override
  void initState() {
    super.initState();
    _map = widget.map;
  }

  @override
  void didUpdateWidget(covariant MapWorkbenchCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.map != widget.map) {
      _map = widget.map;
    }
  }

  CellRange? get _selection {
    if (_anchor == null || _focus == null) return null;
    return CellRange(
      startRow: _anchor!.row,
      endRow: _focus!.row,
      startCol: _anchor!.col,
      endCol: _focus!.col,
    );
  }

  @override
  void dispose() {
    _horizontalController.dispose();
    _verticalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeCell(_map, widget.currentRpm, widget.currentMap);
    final selection = _selection;
    final orientation = MediaQuery.orientationOf(context);
    final isLandscapeFocus = widget.isFocusMode && orientation == Orientation.landscape;
    final contentView = _show3d
        ? _build3dSurface(selection, active)
        : _buildMatrix(active);

    if (widget.isFocusMode) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
        child: SizedBox.expand(
          child: contentView,
        ),
      );
    }

    final header = _buildHeader(selection);
    final helperText = !isLandscapeFocus
        ? Text(
            'Tap: inicio y fin del rango. Mantener presion: editar una celda.',
            style: Theme.of(context).textTheme.bodySmall,
          )
        : null;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        SizedBox(height: isLandscapeFocus ? 4 : 8),
        if (helperText != null) helperText,
        SizedBox(height: isLandscapeFocus ? 6 : 12),
        contentView,
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: content,
      ),
    );
  }

  Widget _buildMatrix(MapCell active) {
    final axisStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        );
    final orientation = MediaQuery.orientationOf(context);
    final isLandscape = orientation == Orientation.landscape;
    final showAxisLabels = !widget.isFocusMode;
    final matrix = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showAxisLabels)
          SizedBox(
            width: isLandscape ? 48 : 40,
            child: Center(
              child: RotatedBox(
                quarterTurns: 3,
                child: Text(
                  '${_map.rowAxisLabel} [${_map.rowAxisUnit}]',
                  style: axisStyle,
                ),
              ),
            ),
          ),
        if (showAxisLabels) const SizedBox(width: 10),
        Expanded(
          child: Column(
            children: [
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFF131A24),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SingleChildScrollView(
                      controller: _horizontalController,
                      scrollDirection: Axis.horizontal,
                      child: SingleChildScrollView(
                        controller: _verticalController,
                        child: _buildMatrixTable(active),
                      ),
                    ),
                  ),
                ),
              ),
              if (showAxisLabels) ...[
                SizedBox(height: isLandscape ? 6 : 10),
                Text(
                  '${_map.columnAxisLabel} [${_map.columnAxisUnit}]',
                  style: axisStyle,
                ),
              ],
            ],
          ),
        ),
      ],
    );

    if (widget.isFocusMode) {
      return matrix;
    }

    return SizedBox(
      height: isLandscape ? 500.0 : 540.0,
      child: matrix,
    );
  }

  Widget _buildHeader(CellRange? selection) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(_map.name, style: Theme.of(context).textTheme.titleMedium),
        if (selection != null) _SelectionBadge(selection: selection),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Tabla'), icon: Icon(Icons.grid_on_rounded)),
            ButtonSegment(value: true, label: Text('3D'), icon: Icon(Icons.view_in_ar_rounded)),
          ],
          selected: {_show3d},
          onSelectionChanged: (value) => _setShow3dMode(value.first),
        ),
        if (!widget.isFocusMode)
          OutlinedButton.icon(
            onPressed: _openFocusMode,
            icon: const Icon(Icons.open_in_full_rounded),
            label: const Text('Foco'),
          ),
        if (_show3d)
          OutlinedButton.icon(
            onPressed: _reset3dView,
            icon: const Icon(Icons.restart_alt_rounded),
            label: const Text('Vista default'),
          ),
        OutlinedButton.icon(
          onPressed: selection == null ? null : _clearSelection,
          icon: const Icon(Icons.clear_rounded),
          label: const Text('Limpiar seleccion'),
        ),
        OutlinedButton.icon(
          onPressed: selection == null ? null : _applyMath,
          icon: const Icon(Icons.calculate_rounded),
          label: const Text('Operar'),
        ),
        OutlinedButton.icon(
          onPressed: selection == null ? null : _smoothSelection,
          icon: const Icon(Icons.blur_on_rounded),
          label: const Text('Suavizar'),
        ),
      ],
    );
  }

  Widget _buildMatrixTable(MapCell active) {
    final selection = _selection;
    final map = _map;

    return Table(
      border: TableBorder.all(color: Colors.white12, width: 0.8),
      defaultColumnWidth: const FixedColumnWidth(72),
      children: [
        TableRow(
          children: [
            _cornerCell(),
            ...map.columnHeaders.map((value) => _headerCell(_formatAxisValue(value))),
          ],
        ),
        ...List.generate(map.rowCount, (displayRow) {
          final row = map.rowCount - 1 - displayRow;
          return TableRow(
            children: [
              _headerCell(_formatAxisValue(map.rowHeaders[row])),
              ...List.generate(map.columnCount, (col) {
                final selected = selection?.contains(row, col) ?? false;
                final isActive = active.row == row && active.col == col;
                final value = map.values[row][col];
                return GestureDetector(
                  onTap: () => _onCellTap(row, col),
                  onLongPress: () => _editSingleCell(row, col, value),
                  child: Container(
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFF355A8B)
                          : isActive
                              ? const Color(0xFF264C42)
                              : const Color(0xFF1A2330),
                      border: Border.all(
                        color: isActive ? Colors.greenAccent.withOpacity(0.7) : Colors.transparent,
                        width: 1.2,
                      ),
                    ),
                    child: Text(
                      _formatCellValue(value),
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                    ),
                  ),
                );
              }),
            ],
          );
        }),
      ],
    );
  }

  Widget _build3dSurface(CellRange? selection, MapCell active) {
    final orientation = MediaQuery.orientationOf(context);
    final height = widget.isFocusMode
        ? double.infinity
        : orientation == Orientation.landscape
            ? 360.0
            : 300.0;

    final surface = Stack(
      fit: StackFit.expand,
      children: [
        _MapSurface3D(
          map: _map,
          selectedRange: selection,
          activeCell: active,
          yaw: _yaw,
          pitch: _pitch,
          resetRevision: _viewResetRevision,
        ),
        Positioned(
          right: 10,
          bottom: 10,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xB3111821),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Text(
                'Arrastrar para rotar',
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
            ),
          ),
        ),
      ],
    );

    if (widget.isFocusMode) {
      return surface;
    }

    return SizedBox(
      height: height,
      width: double.infinity,
      child: surface,
    );
  }

  Widget _cornerCell() {
    return Container(
      height: 38,
      alignment: Alignment.center,
      color: Colors.white.withOpacity(0.06),
      child: const SizedBox.shrink(),
    );
  }

  Widget _headerCell(String text) {
    return Container(
      height: 38,
      alignment: Alignment.center,
      color: Colors.white.withOpacity(0.08),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );
  }

  String _formatAxisValue(double value) {
    return value.toStringAsFixed(0);
  }

  String _formatCellValue(double value) {
    return value.toStringAsFixed(1);
  }

  void _onCellTap(int row, int col) {
    setState(() {
      if (_anchor == null || _focus == null) {
        _anchor = MapCell(row, col);
        _focus = MapCell(row, col);
        return;
      }

      final isSingleCell = _anchor!.row == _focus!.row && _anchor!.col == _focus!.col;
      if (isSingleCell && (_anchor!.row != row || _anchor!.col != col)) {
        _focus = MapCell(row, col);
        return;
      }

      _anchor = MapCell(row, col);
      _focus = MapCell(row, col);
    });
    _notifyStateChanged();
  }

  void _clearSelection() {
    setState(() {
      _anchor = null;
      _focus = null;
    });
    _notifyStateChanged();
  }

  Future<void> _editSingleCell(int row, int col, double initial) async {
    final controller = TextEditingController(text: initial.toStringAsFixed(1));
    final next = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar celda'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          decoration: const InputDecoration(labelText: 'Valor'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(context, double.tryParse(controller.text)),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (next == null) return;
    _commitMap(_map.updateCell(row, col, next));
  }

  Future<void> _applyMath() async {
    final selection = _selection;
    if (selection == null) return;

    final valueController = TextEditingController(text: '1.0');
    MapMathOperation op = MapMathOperation.multiply;

    final payload = await showDialog<(MapMathOperation, double)?>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Operacion sobre seleccion'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButton<MapMathOperation>(
                    value: op,
                    items: const [
                      DropdownMenuItem(value: MapMathOperation.multiply, child: Text('Multiplicar (*)')),
                      DropdownMenuItem(value: MapMathOperation.add, child: Text('Sumar (+)')),
                      DropdownMenuItem(value: MapMathOperation.set, child: Text('Igualar (=)')),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setStateDialog(() => op = value);
                    },
                  ),
                  TextField(
                    controller: valueController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                    decoration: const InputDecoration(labelText: 'Valor operando'),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
                FilledButton(
                  onPressed: () {
                    final operand = double.tryParse(valueController.text);
                    if (operand == null) return;
                    Navigator.pop(context, (op, operand));
                  },
                  child: const Text('Aplicar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (payload == null) return;
    final (opKind, operand) = payload;

    final values = _map.values.map((row) => List<double>.from(row)).toList();
    for (int i = selection.minRow; i <= selection.maxRow; i++) {
      for (int j = selection.minCol; j <= selection.maxCol; j++) {
        final current = values[i][j];
        switch (opKind) {
          case MapMathOperation.multiply:
            values[i][j] = current * operand;
            break;
          case MapMathOperation.add:
            values[i][j] = current + operand;
            break;
          case MapMathOperation.set:
            values[i][j] = operand;
            break;
        }
      }
    }

    _commitMap(_map.copyWith(values: values));
  }

  Future<void> _smoothSelection() async {
    final selection = _selection;
    if (selection == null) return;

    final sfController = TextEditingController(text: '1.0');
    final sf = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Suavizar seleccion'),
        content: TextField(
          controller: sfController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: false),
          decoration: const InputDecoration(labelText: 'Factor suavizado (sf)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(context, double.tryParse(sfController.text)),
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );

    if (sf == null) return;

    final values = _map.values.map((r) => List<double>.from(r)).toList();
    final temp = _map.values.map((r) => List<double>.from(r)).toList();

    final r0 = selection.minRow;
    final r1 = selection.maxRow;
    final c0 = selection.minCol;
    final c1 = selection.maxCol;

    for (int i = r0; i <= r1; i++) {
      for (int j = c0 + 1; j < c1; j++) {
        temp[i][j] = (sf * (values[i][j - 1] + values[i][j + 1]) + values[i][j]) / (2 * sf + 1);
      }
    }

    for (int j = c0; j <= c1; j++) {
      for (int i = r0 + 1; i < r1; i++) {
        values[i][j] = (sf * (temp[i - 1][j] + temp[i + 1][j]) + temp[i][j]) / (2 * sf + 1);
      }
    }

    _commitMap(_map.copyWith(values: values));
  }

  MapCell _activeCell(CalibrationMap map, double rpm, double mapKpa) {
    int row = 0;
    while (row < map.rowHeaders.length - 1 && map.rowHeaders[row] < mapKpa) {
      row++;
    }

    int col = 0;
    while (col < map.columnHeaders.length - 1 && map.columnHeaders[col] < rpm) {
      col++;
    }

    return MapCell(row, col);
  }

  void _commitMap(CalibrationMap next) {
    setState(() {
      _map = next;
    });
    widget.onMapChanged(next);
    _notifyStateChanged();
  }

  Future<void> _openFocusMode() async {
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (context) => _MapFocusScreen(
          title: _map.name,
          initialMap: _map,
          currentRpm: widget.currentRpm,
          currentMap: widget.currentMap,
          onMapChanged: widget.onMapChanged,
        ),
      ),
    );
  }

  bool get show3dMode => _show3d;
  CellRange? get currentSelection => _selection;
  CalibrationMap get currentMapDefinition => _map;

  void setShow3dMode(bool value) {
    _setShow3dMode(value);
  }

  void reset3dView() {
    _reset3dView();
  }

  Future<void> showMathDialog() => _applyMath();

  Future<void> showSmoothDialog() => _smoothSelection();

  void clearCurrentSelection() => _clearSelection();

  void _setShow3dMode(bool value) {
    setState(() => _show3d = value);
    _notifyStateChanged();
  }

  void _reset3dView() {
    setState(() {
      _yaw = _defaultYaw;
      _pitch = _defaultPitch;
      _viewResetRevision++;
    });
    _notifyStateChanged();
  }

  void _notifyStateChanged() {
    widget.onStateChanged?.call();
  }
}

class _MapFocusScreen extends StatefulWidget {
  const _MapFocusScreen({
    required this.title,
    required this.initialMap,
    required this.currentRpm,
    required this.currentMap,
    required this.onMapChanged,
  });

  final String title;
  final CalibrationMap initialMap;
  final double currentRpm;
  final double currentMap;
  final ValueChanged<CalibrationMap> onMapChanged;

  @override
  State<_MapFocusScreen> createState() => _MapFocusScreenState();
}

class _MapFocusScreenState extends State<_MapFocusScreen> {
  final GlobalKey<_MapWorkbenchCardState> _editorKey = GlobalKey<_MapWorkbenchCardState>();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final editorState = _editorKey.currentState;
    return Scaffold(
      key: _scaffoldKey,
      drawer: Drawer(
        child: SafeArea(
          child: _FocusControlPanel(
            map: editorState?.currentMapDefinition ?? widget.initialMap,
            selection: editorState?.currentSelection,
            show3dMode: editorState?.show3dMode ?? false,
            onShowTable: () {
              editorState?.setShow3dMode(false);
              setState(() {});
            },
            onShow3d: () {
              editorState?.setShow3dMode(true);
              setState(() {});
            },
            onResetView: () {
              editorState?.reset3dView();
              setState(() {});
            },
            onClearSelection: editorState?.currentSelection == null
                ? null
                : () {
                    editorState?.clearCurrentSelection();
                    setState(() {});
                  },
            onOperate: editorState?.currentSelection == null
                ? null
                : () async {
                    Navigator.of(context).pop();
                    await editorState?.showMathDialog();
                    if (mounted) setState(() {});
                  },
            onSmooth: editorState?.currentSelection == null
                ? null
                : () async {
                    Navigator.of(context).pop();
                    await editorState?.showSmoothDialog();
                    if (mounted) setState(() {});
                  },
          ),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: SafeArea(
              child: MapWorkbenchCard(
                key: _editorKey,
                map: widget.initialMap,
                currentRpm: widget.currentRpm,
                currentMap: widget.currentMap,
                onMapChanged: widget.onMapChanged,
                isFocusMode: true,
                onStateChanged: () {
                  if (mounted) setState(() {});
                },
              ),
            ),
          ),
          Positioned(
            top: 8,
            left: 8,
            child: SafeArea(
              child: Column(
                children: [
                  _FocusOverlayButton(
                    icon: Icons.menu_rounded,
                    onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  ),
                  const SizedBox(height: 8),
                  _FocusOverlayButton(
                    icon: Icons.arrow_back_rounded,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FocusOverlayButton extends StatelessWidget {
  const _FocusOverlayButton({
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xCC111821),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon),
        splashRadius: 20,
      ),
    );
  }
}

class _FocusControlPanel extends StatelessWidget {
  const _FocusControlPanel({
    required this.map,
    required this.selection,
    required this.show3dMode,
    required this.onShowTable,
    required this.onShow3d,
    required this.onResetView,
    required this.onClearSelection,
    required this.onOperate,
    required this.onSmooth,
  });

  final CalibrationMap map;
  final CellRange? selection;
  final bool show3dMode;
  final VoidCallback onShowTable;
  final VoidCallback onShow3d;
  final VoidCallback onResetView;
  final VoidCallback? onClearSelection;
  final Future<void> Function()? onOperate;
  final Future<void> Function()? onSmooth;

  @override
  Widget build(BuildContext context) {
    final selectionLabel = selection == null
        ? 'Sin seleccion'
        : '${selection!.maxRow - selection!.minRow + 1} x ${selection!.maxCol - selection!.minCol + 1} celdas';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          map.name,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          'Controles del modo foco',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white10),
          ),
          child: Text(selectionLabel),
        ),
        const SizedBox(height: 16),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Tabla'), icon: Icon(Icons.grid_on_rounded)),
            ButtonSegment(value: true, label: Text('3D'), icon: Icon(Icons.view_in_ar_rounded)),
          ],
          selected: {show3dMode},
          onSelectionChanged: (value) {
            if (value.first) {
              onShow3d();
            } else {
              onShowTable();
            }
          },
        ),
        if (show3dMode) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onResetView,
            icon: const Icon(Icons.restart_alt_rounded),
            label: const Text('Vista default'),
          ),
        ],
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onClearSelection,
          icon: const Icon(Icons.clear_rounded),
          label: const Text('Limpiar seleccion'),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: onOperate == null ? null : () => onOperate!.call(),
          icon: const Icon(Icons.calculate_rounded),
          label: const Text('Operar'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onSmooth == null ? null : () => onSmooth!.call(),
          icon: const Icon(Icons.blur_on_rounded),
          label: const Text('Suavizar'),
        ),
        const SizedBox(height: 18),
        Text(
          'Tap: inicio y fin del rango.\nMantener presion: editar una celda.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _SelectionBadge extends StatelessWidget {
  const _SelectionBadge({required this.selection});

  final CellRange selection;

  @override
  Widget build(BuildContext context) {
    final rows = selection.maxRow - selection.minRow + 1;
    final cols = selection.maxCol - selection.minCol + 1;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.lightBlueAccent.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.lightBlueAccent.withOpacity(0.35)),
      ),
      child: Text(
        '$rows x $cols celdas',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _MapSurface3D extends StatefulWidget {
  const _MapSurface3D({
    required this.map,
    required this.selectedRange,
    required this.activeCell,
    required this.yaw,
    required this.pitch,
    required this.resetRevision,
  });

  final CalibrationMap map;
  final CellRange? selectedRange;
  final MapCell activeCell;
  final double yaw;
  final double pitch;
  final int resetRevision;

  @override
  State<_MapSurface3D> createState() => _MapSurface3DState();
}

class _MapSurface3DState extends State<_MapSurface3D> {
  late final DiTreDiController _controller;

  @override
  void initState() {
    super.initState();
    _controller = DiTreDiController(
      rotationX: -48,
      rotationY: -34,
      userScale: 1.05,
      minUserScale: 0.75,
      maxUserScale: 3.5,
      ambientLightStrength: 1,
    );
  }

  @override
  void didUpdateWidget(covariant _MapSurface3D oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetRevision != widget.resetRevision) {
      _controller.update(
        rotationX: -48,
        rotationY: -34,
        rotationZ: 0,
        userScale: 1.05,
        translation: Offset.zero,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 8,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF10161F),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white12),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: DiTreDiDraggable(
                controller: _controller,
                child: DiTreDi(
                  figures: _buildFigures(),
                  controller: _controller,
                  config: const DiTreDiConfig(
                    defaultLineWidth: 1,
                    defaultPointWidth: 7,
                    supportZIndex: true,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 14,
              top: 12,
              child: _Map3dAxisLabel(
                color: const Color(0xFF57E7FF),
                text: widget.map.name.contains('Encendido') ? 'SP [%]' : 'VE [%]',
              ),
            ),
            Positioned(
              left: 14,
              bottom: 18,
              child: _Map3dAxisLabel(
                color: const Color(0xFFFFB11F),
                text: '${widget.map.rowAxisLabel} [${widget.map.rowAxisUnit}]',
              ),
            ),
            Positioned(
              right: 74,
              bottom: 18,
              child: _Map3dAxisLabel(
                color: const Color(0xFF30D8FF),
                text: '${widget.map.columnAxisLabel} [${widget.map.columnAxisUnit}]',
              ),
            ),
            Positioned(
              right: 14,
              top: 26,
              bottom: 44,
              child: _Map3dLegend(
                label: widget.map.name.contains('Encendido') ? 'SP [%]' : 'VE [%]',
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Model3D> _buildFigures() {
    final figures = <Model3D>[];
    final valueMin = widget.map.values.expand((row) => row).reduce(min);
    final valueMax = widget.map.values.expand((row) => row).reduce(max);
    final valueSpan = max(valueMax - valueMin, 0.0001);
    final rpmMax = max(widget.map.columnHeaders.last, 1.0);
    final mapMax = max(widget.map.rowHeaders.last, 1.0);

    vector.Vector3 pointFor(double row, double col, {double? forcedValueNorm}) {
      final c0 = col.floor().clamp(0, widget.map.columnCount - 1);
      final c1 = col.ceil().clamp(0, widget.map.columnCount - 1);
      final r0 = row.floor().clamp(0, widget.map.rowCount - 1);
      final r1 = row.ceil().clamp(0, widget.map.rowCount - 1);
      final colT = col - c0;
      final rowT = row - r0;
      final rpm = lerpDouble(widget.map.columnHeaders[c0], widget.map.columnHeaders[c1], colT)!;
      final mapKpa = lerpDouble(widget.map.rowHeaders[r0], widget.map.rowHeaders[r1], rowT)!;
      final top = lerpDouble(widget.map.values[r0][c0], widget.map.values[r0][c1], colT)!;
      final bottom = lerpDouble(widget.map.values[r1][c0], widget.map.values[r1][c1], colT)!;
      final valueNorm = forcedValueNorm ?? ((lerpDouble(top, bottom, rowT)! - valueMin) / valueSpan);
      return vector.Vector3(
        (rpm / rpmMax - 0.5) * 9.0,
        valueNorm * 4.1,
        (mapKpa / mapMax - 0.5) * 5.8,
      );
    }

    final floorPaint = const Color(0x3330D8FF);
    for (int i = 0; i <= 16; i++) {
      final t = i / 16;
      final width = i.isEven ? 1.15 : 0.65;
      figures.add(
        Line3D(
          pointFor(t * (widget.map.rowCount - 1), 0, forcedValueNorm: 0),
          pointFor(t * (widget.map.rowCount - 1), widget.map.columnCount - 1, forcedValueNorm: 0),
          width: width,
          color: floorPaint,
        ),
      );
      figures.add(
        Line3D(
          pointFor(0, t * (widget.map.columnCount - 1), forcedValueNorm: 0),
          pointFor(widget.map.rowCount - 1, t * (widget.map.columnCount - 1), forcedValueNorm: 0),
          width: width,
          color: floorPaint,
        ),
      );
    }

    figures.add(Line3D(pointFor(0, 0, forcedValueNorm: 0), pointFor(0, widget.map.columnCount - 1, forcedValueNorm: 0), width: 2.2, color: const Color(0xFF30D8FF)));
    figures.add(Line3D(pointFor(0, 0, forcedValueNorm: 0), pointFor(widget.map.rowCount - 1, 0, forcedValueNorm: 0), width: 2.2, color: const Color(0xFFFFB11F)));
    figures.add(Line3D(pointFor(0, 0, forcedValueNorm: 0), pointFor(0, 0, forcedValueNorm: 1), width: 2.2, color: const Color(0xFF57E7FF)));

    const density = 8;
    for (int row = 0; row < widget.map.rowCount; row++) {
      vector.Vector3? previous;
      final steps = (widget.map.columnCount - 1) * density;
      for (int step = 0; step <= steps; step++) {
        final col = step / density;
        final current = pointFor(row.toDouble(), col);
        if (previous != null) {
          figures.add(Line3D(previous, current, width: 1.35, color: _lineColor(current.y / 4.1)));
        }
        previous = current;
      }
    }

    for (int col = 0; col < widget.map.columnCount; col++) {
      vector.Vector3? previous;
      final steps = (widget.map.rowCount - 1) * density;
      for (int step = 0; step <= steps; step++) {
        final row = step / density;
        final current = pointFor(row, col.toDouble());
        if (previous != null) {
          figures.add(Line3D(previous, current, width: 0.9, color: _lineColor(current.y / 4.1).withOpacity(0.62)));
        }
        previous = current;
      }
    }

    final activeTop = pointFor(widget.activeCell.row.toDouble(), widget.activeCell.col.toDouble());
    final activeBase = pointFor(widget.activeCell.row.toDouble(), widget.activeCell.col.toDouble(), forcedValueNorm: 0);
    figures.add(Line3D(activeBase, activeTop, width: 1.5, color: Colors.white.withOpacity(0.72)));
    figures.add(Point3D(activeTop, width: 9, color: Colors.white));

    final selection = widget.selectedRange;
    if (selection != null) {
      final a = pointFor(selection.minRow.toDouble(), selection.minCol.toDouble());
      final b = pointFor(selection.minRow.toDouble(), selection.maxCol.toDouble());
      final c = pointFor(selection.maxRow.toDouble(), selection.maxCol.toDouble());
      final d = pointFor(selection.maxRow.toDouble(), selection.minCol.toDouble());
      figures.addAll([
        Line3D(a, b, width: 2, color: Colors.white),
        Line3D(b, c, width: 2, color: Colors.white),
        Line3D(c, d, width: 2, color: Colors.white),
        Line3D(d, a, width: 2, color: Colors.white),
      ]);
    }

    return figures;
  }

  Color _lineColor(double normalizedValue) {
    final value = normalizedValue.clamp(0.0, 1.0);
    if (value < 0.5) {
      return Color.lerp(const Color(0xFF18D7D0), const Color(0xFFA9DA37), value / 0.5)!;
    }
    return Color.lerp(const Color(0xFFA9DA37), const Color(0xFFFF5A2A), (value - 0.5) / 0.5)!;
  }
}

class _Map3dAxisLabel extends StatelessWidget {
  const _Map3dAxisLabel({
    required this.color,
    required this.text,
  });

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: color,
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _Map3dLegend extends StatelessWidget {
  const _Map3dLegend({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFFDCE8F3),
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: Row(
            children: [
              Container(
                width: 10,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: const LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Color(0xFF18D7D0),
                      Color(0xFFA9DA37),
                      Color(0xFFFF5A2A),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('100', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                  Text('50', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                  Text('0', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
