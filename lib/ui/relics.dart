import 'package:material_ui/material_ui.dart';

/// The same artwork identifies an item on the belt, in the forge and at
/// the merchant. Flutter decodes each transparent atlas once per cache.
class _Tile extends StatelessWidget {
  const _Tile(this.sheet, this.cell, this.size, {this.columns = 4});
  final String sheet;
  final int cell, columns;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fraction = 1 / columns;
    return SizedBox.square(
      dimension: size,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment(
            2 * (cell % columns) / (columns - 1) - 1,
            2 * (cell ~/ columns) / (columns - 1) - 1,
          ),
          minWidth: size / fraction,
          maxWidth: size / fraction,
          minHeight: size / fraction,
          maxHeight: size / fraction,
          child: Image.asset(
            'assets/images/$sheet.webp',
            fit: BoxFit.fill,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}

class ItemArt extends StatelessWidget {
  const ItemArt(this.id, {super.key, this.size = 32});
  final int id;
  final double size;
  @override
  Widget build(BuildContext context) =>
      _Tile('armory', id >= 0 && id < 13 ? id : 15, size);
}

const _stocks = [
  'wood',
  'stone',
  'iron',
  'gold',
  'herb',
  'crystal',
  'void',
  'divine',
];

class ResourceArt extends StatelessWidget {
  const ResourceArt(this.keyName, {super.key, this.size = 24});
  final String keyName;
  final double size;
  @override
  Widget build(BuildContext context) {
    final i = _stocks.indexOf(keyName);
    return _Tile('treasury', i < 0 ? 11 : i, size);
  }
}

const _powers = [
  'Furia',
  'Égida',
  'Centella',
  'Esencia',
  'Bastión',
  'Artesano',
  'Aurora',
  'Halo',
  'Drenaje',
  'Abismo',
  'Manada',
  'Galope',
  'Corte',
  'Bálsamo',
  'Tempestad',
  'Poción',
];

/// Reuse the hand-painted flask outline and move the red pigment to match
/// the selected brew. Whites and dark edges stay neutral in the palette.
class FlaskArt extends StatelessWidget {
  const FlaskArt(this.slot, {super.key, this.size = 32});
  final int slot;
  final double size;
  @override
  Widget build(BuildContext context) {
    final (r, g, b) = switch (slot) {
      1 => (.12, 1.0, .31),
      2 => (.05, .64, 1.0),
      3 => (1.0, .39, .0),
      4 => (1.0, .81, .14),
      5 => (.68, .15, 1.0),
      6 => (.24, 1.0, .94),
      _ => (1.0, .0, .0),
    };
    return ColorFiltered(
      colorFilter: ColorFilter.matrix([
        r,
        1 - r,
        0,
        0,
        0,
        g,
        1 - g,
        0,
        0,
        0,
        b,
        -b,
        1,
        0,
        0,
        0,
        0,
        0,
        1,
        0,
      ]),
      child: SkillArt('Poción', size: size),
    );
  }
}

class SkillArt extends StatelessWidget {
  const SkillArt(this.name, {super.key, this.size = 32});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    final index = _powers.indexOf(switch (name) {
      'Rayo' => 'Centella',
      'Bloquear' => 'Égida',
      'Escarcha' => 'Esencia',
      'Pira' => 'Furia',
      'Jardín' => 'Aurora',
      'Laberinto' => 'Bastión',
      'Cadena' => 'Galope',
      'Falla' => 'Artesano',
      'Sangría' => 'Drenaje',
      'Cataclismo' => 'Abismo',
      'Apoteosis' => 'Halo',
      _ => name,
    });
    return index < 0
        ? Sigil('star', size: size)
        : _Tile('talents', index, size);
  }
}

const _icons = [
  'trophy',
  'flame',
  'helmet',
  'temple',
  'market',
  'ritual',
  'dusk',
  'wreath',
  'tower',
  'wall',
  'trap',
  'mill',
  'paw',
  'library',
  'clock',
  'horn',
];

class Sigil extends StatelessWidget {
  const Sigil(this.name, {super.key, this.size = 30});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    final tool = const ['tools', 'bag', 'chest'].indexOf(name);
    if (tool >= 0) return _Tile('armory', 13 + tool, size);
    final badge = const [
      'heart',
      'shield',
      'book',
      'star',
      'altar',
      'scroll',
      'gear',
      'map',
    ].indexOf(name);
    if (badge >= 0) return _Tile('treasury', 8 + badge, size);
    final i = _icons.indexOf(name);
    return _Tile('regalia', i < 0 ? 1 : i, size);
  }
}

class MerchantArt extends StatelessWidget {
  const MerchantArt(this.index, this.size, {super.key});
  final int index;
  final double size;
  @override
  Widget build(BuildContext context) =>
      _Tile('caravan', index, size, columns: 2);
}
