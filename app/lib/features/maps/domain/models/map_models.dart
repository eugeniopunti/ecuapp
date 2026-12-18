enum MapKind { injection, ignition }

class MapCell {
  const MapCell(this.row, this.col);

  final int row;
  final int col;
}

class CellRange {
  const CellRange({
    required this.startRow,
    required this.endRow,
    required this.startCol,
    required this.endCol,
  });

  final int startRow;
  final int endRow;
  final int startCol;
  final int endCol;

  int get minRow => startRow < endRow ? startRow : endRow;
  int get maxRow => startRow > endRow ? startRow : endRow;
  int get minCol => startCol < endCol ? startCol : endCol;
  int get maxCol => startCol > endCol ? startCol : endCol;

  bool contains(int row, int col) {
    return row >= minRow && row <= maxRow && col >= minCol && col <= maxCol;
  }
}

enum MapMathOperation { multiply, add, set }
