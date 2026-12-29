part of 'scene.dart';

// Indexed pixel layers, anchored at the feet. A dot is transparent. The same
// masks are used by the world, the HUD and the animated equipment portrait.
// Only the palette changes with appearance, so no colour replacement pass or
// per-outfit texture is needed on the device.
class _HeroPixels {
  final _Brush b;
  final _Look look;
  final Map<String, int> colors;

  _HeroPixels(this.b, this.look) : colors = _palette(look);

  static Map<String, int> _palette(_Look look) {
    final dark = look.stage < 0;
    final rank = look.stage.abs();
    final suit = look.outfit;
    final custom = suit != _Livery.original;
    final skin = const [
      [0x924456, 0xe4856c, 0xffbc93, 0xffe3bc],
      [0x843f46, 0xc56346, 0xed925c, 0xffcc89],
      [0x672d3a, 0x9f493e, 0xd57848, 0xf8b068],
      [0x512137, 0x813939, 0xac5940, 0xdf8651],
      [0x361c31, 0x58273a, 0x804033, 0xbc6950],
    ][look.skin];
    final hair = const [
      [0x171428, 0x322136, 0x614054, 0xb37852],
      [0x351c29, 0x703432, 0xae5b3b, 0xf69d49],
      [0x141429, 0x242541, 0x393f61, 0x7982a0],
      [0x591e30, 0xb1382e, 0xe96630, 0xffac4b],
    ][look.hair];
    final cape = dark
        ? 0x7032b6
        : rank >= 3
        ? 0xba6b26
        : custom
        ? suit.dye
        : 0x245db7;
    final gold = dark && rank >= 2
        ? 0xc079ff
        : rank >= 2
        ? 0xffc447
        : suit.metal;
    final linen = dark && rank >= 2 ? 0x796596 : suit.stone;
    return {
      '#': 0x100f21,
      'k': 0x25172b,
      'd': hair[0],
      'h': hair[1],
      'i': hair[2],
      'j': hair[3],
      'r': skin[0],
      's': skin[1],
      't': skin[2],
      'u': skin[3],
      'm': 0x4b2632,
      'b': 0x87402b,
      'l': 0xe08d41,
      'c': _mix(linen, 0x171334, .67),
      'f': _mix(linen, 0x473459, .34),
      'p': linen,
      'q': _mix(linen, 0xffffec, .83),
      'a': _mix(cape, 0x110e28, .7),
      'n': _mix(cape, 0x131333, .40),
      'o': cape,
      'y': _mix(cape, dark ? 0xf392ff : 0x8dfbff, .35),
      'z': _mix(cape, dark ? 0xffc0ff : 0xc2faff, .7),
      'A': _mix(gold, 0x32162f, .75),
      'B': _mix(gold, 0x802732, .47),
      'G': gold,
      'H': _mix(gold, 0xffffed, .72),
      'X': dark ? 0xfe6fff : 0xffc322,
      'W': dark ? 0xffceff : 0xffffc9,
      'e': rank > 0 ? (dark ? 0xff82ff : 0xffcc23) : 0x221729,
      'v': rank > 0 ? (dark ? 0xf9dfff : 0xfffada) : 0x513447,
    };
  }

  // Encode horizontal runs once per atlas miss. No drawing or parsing on a hit.
  void tile(int x, int y, List<String> rows) {
    for (final row in rows) {
      for (var i = 0; i < row.length;) {
        final key = row[i];
        var stop = i + 1;
        while (stop < row.length && row[stop] == key) {
          stop++;
        }
        if (key != '.') b.box(x + i, y, stop - i, 1, colors[key]!);
        i = stop;
      }
      y++;
    }
  }

  void head(int f, {bool back = false, bool blink = false}) {
    final female = look.gender == 1;
    final rank = look.stage.abs();
    // The ponytail is a separate anchored lock, never stretched with the face.
    if (female || look.hair == 3) {
      tile(-14, -39 + (f == 3 || f == 4 ? 1 : 0), const [
        '.....#####',
        '....#ijhdd#',
        '...#jihddh#',
        '...#ihddih#',
        '..#ihhdiih#',
        '..#hdddihd#',
        '..#dhhdhh#',
        '.#diihdhh#',
        '.#ihhddhd#',
        '#hddhdhh#',
        '#ddhhdhd#',
        '.#hhddh#',
        '..#ddh#',
        '.#dhh#',
        '.#hd#',
        '.##',
      ]);
    }
    // Three-quarter face. Brow, nose and jaw angle towards the weapon hand.
    tile(-8, -42, const [
      '....#########',
      '..##dddddhhhh##',
      '.#dhhddddhhhhh##',
      '.#hdddhhhhhdddhd#',
      '#hdddhhddddrssrr#',
      '#ddhhhddrsttuuts#',
      '#hhhhdrstttuuuutr#',
      '#ddhdrsttttttuutr#',
      '.#hdtrrstssttuusr#',
      '.#hrutshteevutur#',
      '.#drsrrttvetutusr#',
      '..#dsrsttttttsuu#',
      '...#ddrstttuutt#',
      '....##rssttmmts#',
      '......#rrsttts#',
      '.......#rrrss#',
    ]);
    if (female) {
      tile(0, -34, const [
        'kkkt.tkkk',
        'kqeeu.teq',
        '.uveu.teu',
        '.ttttstu',
        '.stuuttr',
        '..ttbrs',
        '...tss#',
      ]);
      tile(-5, -30, const ['.G', '.H']);
    } else {
      tile(0, -34, const ['kkkttutkk', 'sqveeutee', 'tuqeuutek']);
    }
    if (blink) tile(0, -33, const ['stkkktukk', 'ttttuutut']);
    if (look.face == 1) tile(-1, -33, const ['.r', 'r', 'sr', '.rs', '..r']);
    if (look.face == 2)
      tile(-2, -32, const [
        'dh.......',
        'dhhtt...t',
        'hhdhh..hh#',
        'dhhddhmhd#',
        '.dihhdhh#',
        '..ddihhd#',
        '....###',
      ]);
    if (look.face == 3) tile(-2, -32, const ['.n..o', 'onyyo', '.noo', '..n']);
    if (rank > 0) {
      tile(-3, -33, const ['G....', 'XW...', '.XX..', '...X.']);
      if (!blink) tile(2, -33, const ['XW...X', 'X....W']);
    }
    if (back)
      tile(-8, -41, const [
        '...###########',
        '..#ihhdddhiiihh#',
        '.#ihhhhhhddhhddh#',
        '#ihddhhddhhdddhh#',
        '#hhddhhihhhhdhdd#',
        '#hdhhhhhdhhhhhhd#',
        '#dhhhddhhdddhhhd#',
        '#dddhihhdhidhddds#',
        '#ihddhhdhhhhddhst#',
        '#ddhhhddhdhhddhst#',
        '.#dhhdddhhdhdddr#',
        '..#dddhhdddhddh#',
        '.#ddhhddhhhdd#',
        '...#dddhdhdr#',
        '....##ddrr#',
      ]);
    // Four hair silhouettes and their reflected highlights.
    switch (look.hair) {
      case 0:
        tile(-10, -46, const [
          '.....##..#####',
          '....#hij#hhijhh##',
          '..##jiiihddihdhijh#',
          '..#iihhhdhhhhdhhh##',
          '.#ihhdhiihhhdddhiih#',
          '##hddhiihhdddhihhhd#',
          '.#hhihhhdddhhhdddhd#',
          '#hiihddhhhhhdddhddh#',
          '#hhdhhhddhdhhdddh##',
          '.#dddhhhd#..dd#..#',
          '#ihdhdhhdd#..#',
          '#hdhhddhd#',
          '.#hddh#dh#',
          '..#dd#.d#',
          '...##...#',
        ]);
      case 1:
        tile(-11, -46, const [
          '...####',
          '..#jjiih##',
          '.#jihihdh#####',
          '.#ihhdddhijhhj##',
          '.#dhd#Bhhihhihih##',
          '..##AGHhhihhhdhhih#',
          '...#HGiihhhhdddhih#',
          '...#iidddhhhdhhhdh#',
          '...#hhdhhdhhddddd#',
          '...#dihhhdddhdd##',
          '....#dhhdd##.d#',
          '....#hdddh#..#',
          '.....#h#dh#',
          '.......#dd#',
        ]);
      case 2:
        tile(-9, -45, const [
          '......######',
          '...###jjiiih###',
          '..#jiihihhhihhi#',
          '.#iihdhdhihhddhh#',
          '.#hhdhdhhdddhhddh#',
          '#hhhdhdhddhdhdhhd#',
          '#dhdhdddhhddddd##',
          '.#dddhdddhdd#..#',
          '.#dddhd##.#',
          '..#ddhd#',
          '...##dh#',
        ]);
      case 3:
        tile(-10, -46, const [
          '.......########',
          '....###jjiihijj##',
          '...#jjiiihdhhiiih#',
          '..#jihhhhjhihdhhih#',
          '..#ihdhijhddihhddh#',
          '.#jihhjhhdddhhihhih#',
          '.#ihdhhddhhdddhhihh#',
          '#ihhdhdhhiihdddhdhh#',
          '#hhddhdhihhhd#.#.hd#',
          '#ihdhddihdhh#.....#',
          '#hddhdhihdh#',
          '.#hhddhhdh#',
          '.#ddh#dhh#',
          '..#dd#dh#',
          '..#dh#dd#',
          '.#hd#..#',
        ]);
    }
    if (rank >= 3) {
      if (look.stage < 0) {
        for (final m in [false, true]) {
          b.flip(
            m,
            () => tile(3, -51, const [
              '.........#',
              '........#G#',
              '.......#GA#',
              '......#HBA#',
              '......#GA#',
              '....##GBA#',
              '...#hGBA#',
              '..#hBAB#',
              '.#HGBBA#',
              '#GBBAA#',
              '##AA##',
            ]),
          );
        }
        tile(-7, -42, const [
          'X...A...X....A',
          'AXG.AGAGHGAGA.',
          '.AAXGAGXWXBGA.',
          '...AA.AHXA.A..',
          '.......XA.....',
        ]);
      } else {
        for (final m in [false, true]) {
          b.flip(
            m,
            () => tile(0, -48, const [
              '........H',
              '.......GH',
              '......HG..G',
              '....H.GB.GH',
              '....GBB.GB',
              '...HBBHGBA',
              '..HGAGHGA',
              'HGGBBBA',
              'BBBA',
            ]),
          );
        }
        tile(0, -43, const ['.G.', 'GHG', 'BXB', '.B.']);
      }
    } else if (look.outfit != _Livery.original) {
      if (look.outfit == _Livery.ares) {
        tile(-14, -48, const [
          '...#####',
          '..#yyoooh##',
          '.#zyooonnno#',
          '#yononnanaoo#',
          '#onannaaa#on#',
          '#na.an#...BA',
          '#a..a....GGA',
        ]);
      } else {
        tile(-13, -45, const [
          'H....H',
          '.HG..HG',
          '..HG.GGB',
          'H..HGBGB',
          '.HG.GBGB',
          '...GGHBB',
          '.....GBB',
        ]);
      }
      tile(-8, -40, const [
        'BG.....GBBAGHHGB',
        'GHGGHGBAA......',
        'AooGA..........',
        '.BB............',
      ]);
    }
  }
}
