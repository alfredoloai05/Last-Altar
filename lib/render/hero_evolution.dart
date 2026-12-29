part of 'scene.dart';

extension _HeroAscension on _HeroPixels {
  void ascension(int frame, bool particles) {
    final twilight = look.stage < 0;
    final lift = const [0, -1, -2, -2, -1, 0, 1, 1][frame];
    if (look.stage.abs() == 4) {
      for (final mirror in [false, true]) {
        b.flip(mirror, () {
          if (twilight) {
            tile(5, -44 + lift, const [
              '...................#',
              '..................#X',
              '.................#X#',
              '..............###XB#',
              '...........###GXXBa#',
              '.........##GXGBAAB#',
              '........#GXBAaaaBA#',
              '.......#GBAaadnaBA#',
              '......#XAaanondnAB#',
              '.....#XAaononannBA#',
              '....#GBaoyonaonnaB#',
              '...#GAaoyonaaonnaAB#',
              '..#XBanoynaanoonana#',
              '.#GAaoyonaaonyaonano#',
              '.#Aanonnnnaoyononnan#',
              '#Baoonnaanoyonyonoan#',
              '#GannaAannoonayoonaa#',
              '#BnaABAanonnanyoonaa#',
              '#naAGAannonaaoyonnaa#',
              '#aGBAaononaanyyona#a#',
              'aGBAanoonaaonyonaa#.#',
              'aAaaooonaaononaaa#',
              'aaayonaaanonna#a#',
              'onnoanaanonna#.a#',
              'ooannnaoonaa#..a#',
              'aannoaaonaa#...#',
              'anooaanaaa#',
              'nooaaana#',
              'ooaaan#',
              'aaaaan#',
              'aaan#',
              'aan#',
              'an#',
            ]);
          } else {
            // Graduated primary feathers, then an overlapping row of coverts.
            for (int i = 4; i >= 0; i--) {
              tile(5 - i, -46 + lift + i * 5, const [
                '.....................H',
                '....................Hq',
                '...................Hqp',
                '.................HHqpf',
                '...............HHqqqpf',
                '.............HHqqqqpfB',
                '...........HGqqqqqppf',
                '.........HGqqqpppppfB',
                '.......BHqqqpppppffB',
                '.....BHqqppppfffBB',
                '....HGqpppffffBG',
                '..BHqpppffBBGG',
                '.GHppffBGGA',
                'BGpfBBGA',
                'BBBBA',
              ]);
            }
            tile(5, -34 + lift, const [
              '.......H',
              '......HG',
              '....HHGB',
              '...HGGBB...G',
              '..HGGGBA..GB',
              '.HGBBBAAGGB',
              'HGBAXXGBBA',
              'GGAXWXABA..G',
              'BBAAXABGGGB',
              'BAAGGGBBBA',
              'GGGBBAAA',
              'BGBAA',
            ]);
          }
        });
      }
    }
    // Separate signs of the two paths, visible even without particles.
    if (look.stage >= 3) {
      tile(-12, -52 + lift, const [
        '.......BBBBBBBBBBB',
        '...BGHHHGGGGGGGGHHHGB',
        '.GHG...............GHG',
        'HH.......G.W.G.......HH',
        '.GHG...G...H...G...GHG',
        '...BGHHGHGGWGGHGHHGB',
        '.......A.BGHGB.A',
      ]);
    }
    if (particles) {
      for (final m in [false, true]) {
        b.flip(m, () {
          for (int i = 0; i < 4; i++) {
            final x = 13 + (7 * i + frame ~/ 3) % 14,
                y = -5 - ((i * 11 + frame * 2 + (m ? 6 : 0)) % 41);
            if (i == 0 && frame.isEven) {
              tile(x, y, const ['.X', 'XWX', '.X']);
            } else {
              b.dot(x, y, colors[(i + frame) % 3 == 0 ? 'W' : 'X']!);
            }
          }
        });
      }
    }
  }
}
