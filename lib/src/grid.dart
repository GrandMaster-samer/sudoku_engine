/// Grid geometry and helpers. A grid is a `List<int>` of length 81,
/// row-major, with 0 meaning "empty" and 1..9 the digits.
///
/// Candidate sets are 9-bit masks: digit d is bit `1 << (d - 1)`.
library;

const int kCells = 81;
const int kAllDigits = 0x1FF;

int bitOf(int digit) => 1 << (digit - 1);
int rowOf(int cell) => cell ~/ 9;
int colOf(int cell) => cell % 9;
int boxOf(int cell) => (cell ~/ 27) * 3 + (cell % 9) ~/ 3;

/// Human-friendly cell name, 1-based: `R3C5`.
String cellName(int cell) => 'R${rowOf(cell) + 1}C${colOf(cell) + 1}';

/// Houses 0-8 are rows, 9-17 columns, 18-26 boxes.
String houseName(int house) {
  if (house < 9) return 'row ${house + 1}';
  if (house < 18) return 'column ${house - 8}';
  return 'box ${house - 17}';
}

final List<int> _popTable = List<int>.generate(512, _popSlow);
int _popSlow(int m) => m == 0 ? 0 : (m & 1) + _popSlow(m >> 1);

/// Number of set bits in a 9-bit mask.
int popcount9(int mask) => _popTable[mask & kAllDigits];

/// Digits contained in [mask], ascending.
List<int> digitsOf(int mask) => [
      for (var d = 1; d <= 9; d++)
        if (mask & bitOf(d) != 0) d,
    ];

/// The lowest digit in a non-empty mask.
int lowestDigit(int mask) {
  for (var d = 1; d <= 9; d++) {
    if (mask & bitOf(d) != 0) return d;
  }
  throw ArgumentError('empty mask');
}

/// The 27 houses, each a list of 9 cell indices in fixed order.
final List<List<int>> houses = List<List<int>>.unmodifiable([
  for (var r = 0; r < 9; r++) [for (var c = 0; c < 9; c++) r * 9 + c],
  for (var c = 0; c < 9; c++) [for (var r = 0; r < 9; r++) r * 9 + c],
  for (var b = 0; b < 9; b++)
    [
      for (var i = 0; i < 9; i++)
        ((b ~/ 3) * 3 + i ~/ 3) * 9 + (b % 3) * 3 + i % 3,
    ],
]);

/// The 3 houses a cell belongs to: [row, 9 + col, 18 + box].
List<int> housesOfCell(int cell) =>
    [rowOf(cell), 9 + colOf(cell), 18 + boxOf(cell)];

bool _sharesHouse(int a, int b) =>
    rowOf(a) == rowOf(b) || colOf(a) == colOf(b) || boxOf(a) == boxOf(b);

/// The 20 peers of each cell, ascending.
final List<List<int>> peers = List<List<int>>.unmodifiable([
  for (var i = 0; i < kCells; i++)
    [
      for (var j = 0; j < kCells; j++)
        if (j != i && _sharesHouse(i, j)) j,
    ],
]);

bool arePeers(int a, int b) => a != b && _sharesHouse(a, b);

/// Parses 81 chars of `1-9` with `0` or `.` for empty. Whitespace ignored.
List<int> parseGrid(String text) {
  final chars = text.replaceAll(RegExp(r'\s'), '');
  if (chars.length != kCells) {
    throw FormatException('Expected 81 cells, got ${chars.length}', text);
  }
  return [
    for (final ch in chars.split(''))
      if (ch == '.' || ch == '0')
        0
      else if ('123456789'.contains(ch))
        int.parse(ch)
      else
        throw FormatException('Invalid cell character "$ch"', text),
  ];
}

/// Compact 81-char form, `.` for empty.
String formatGrid(List<int> grid) =>
    grid.map((v) => v == 0 ? '.' : '$v').join();

/// Multi-line form for logs and debugging.
String prettyGrid(List<int> grid) {
  final sb = StringBuffer();
  for (var r = 0; r < 9; r++) {
    if (r % 3 == 0 && r > 0) sb.writeln('------+-------+------');
    for (var c = 0; c < 9; c++) {
      if (c % 3 == 0 && c > 0) sb.write('| ');
      final v = grid[r * 9 + c];
      sb.write(v == 0 ? '. ' : '$v ');
    }
    sb.writeln();
  }
  return sb.toString();
}

void checkGridShape(List<int> grid) {
  if (grid.length != kCells) {
    throw ArgumentError('Grid must have 81 cells, got ${grid.length}');
  }
  for (final v in grid) {
    if (v < 0 || v > 9) throw ArgumentError('Cell value out of range: $v');
  }
}

/// Peers of [cell] currently holding the same digit as `grid[cell]`
/// (or as [value] if given). Empty list = no rule violation.
List<int> conflictsAt(List<int> grid, int cell, [int? value]) {
  final v = value ?? grid[cell];
  if (v == 0) return const [];
  return [for (final p in peers[cell]) if (grid[p] == v) p];
}

/// True if no house contains a repeated digit (empty cells ignored).
bool hasNoConflicts(List<int> grid) {
  for (final house in houses) {
    var seen = 0;
    for (final cell in house) {
      final v = grid[cell];
      if (v == 0) continue;
      if (seen & bitOf(v) != 0) return false;
      seen |= bitOf(v);
    }
  }
  return true;
}

/// True if every cell is filled and every house holds 1..9 exactly once.
bool isSolvedGrid(List<int> grid) =>
    grid.length == kCells && !grid.contains(0) && hasNoConflicts(grid);
