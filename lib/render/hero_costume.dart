part of 'scene.dart';

extension _HeroCostume on _HeroPixels {
  // Two ribbons of the chlamys. The shoulder is pinned while loose folds drift.
  void cloak(int f, bool walking) {
    final lift = const [0, 1, 2, 1, 0, -1, -2, -1][f];
    const mantle = [
      '..................######',
      '...............###yzzoyn#',
      '.............##zyyoononn#',
      '..........###yyooonnonann#',
      '.......###yyooyooonooonna#',
      '....###yyoooooooonnoynnaa#',
      '..##yoGnooooooonnaoyoonaa#',
      '.#yooGnooooonnnaaoyyoonna#',
      '#yooGnoooonnnaaaooyoonaa#',
      '.#oGnooonnnnaaaooyoonaaa#',
      '..#Bnoonnnaaaaooyoonnaa#',
      '..#Gnnnnaaaaanoooonaaaa#',
      '.#Gnooonaaaaanoonnaaaan#',
      '#Gnnonna##aannonnaaaan#',
      '##nna###.#annnnaaaaan#',
      '..##......#aannaaano#',
      '...........#aanannnn#',
      '...........#aaanon#',
      '..........#annony#',
      '.........#aGnnyo#',
      '........#nGonnoa#',
      '......##nBGnnaa#',
      '.....#naBana###',
      '....#aa#####',
      '....###',
    ];
    for (int i = 0; i < mantle.length; i++) {
      final dx = ((i / 24) * (walking ? -4 + lift : lift)).round();
      final dy = -29 + i - (walking ? i ~/ 4 : 0);
      tile(-24 + dx, dy, [mantle[i]]);
    }
  }

  void legs(int f, bool idle) {
    // The rear sandal sits one pixel further up on the ground plane.
    for (final near in [false, true]) {
      final phase = (f + (near ? 0 : 4)) % 8;
      final step = idle ? 0 : const [-5, -3, 0, 4, 5, 3, 1, -2][phase];
      final lift = idle ? 0 : const [0, 2, 4, 2, 0, 0, 0, 0][phase];
      final x = (near ? -6 : 4) + step, foot = (near ? 0 : -1) - lift;
      // Follow the bent knee rather than sliding the entire leg.
      final knee = (near ? -6 : 4) + step ~/ 2 + lift ~/ 2;
      final hip = near ? -4 : 3;
      for (int i = 0; i < 7; i++) {
        final sx = hip + ((knee - hip) * i / 6).round();
        tile(sx - 3, -15 + i - lift ~/ 2, [near ? '#sttur#' : '#rstsr#']);
      }
      const shins = [
        '#rstu#',
        '#stus#',
        '#GBlB#',
        '#mbbm#',
        '#rltm#',
        '#lmbb#',
        '#mbll#',
        '#sttm#',
      ];
      const greaves = [
        '#AGHB#',
        '#GBBA#',
        '#nGBa#',
        '#nBGa#',
        '#aHBa#',
        '#nGBa#',
        '#AGGB#',
        '#ABBm#',
      ];
      for (int i = 0; i < 8 - lift ~/ 2; i++) {
        final dx = x + ((knee - x) * i / (7 - lift ~/ 2)).round();
        tile(dx - 3, foot - i - 4, [
          (look.stage.abs() >= 2 || look.armor >= 0 ? greaves : shins)[7 - i],
        ]);
      }
      tile(
        x - 3,
        foot - 4,
        near
            ? const ['#lmmms#', '#mtsbttt#', '#blblmsll#', '.#########']
            : const ['#bmmms#', '#mrsbstts#', '#bmbbmbll#', '.#########'],
      );
    }
  }

  // The far leg is hidden behind the saddle. Keep the stirrup fixed
  // relative to the horse while the rider breathes or swings a weapon.
  void ridingLeg() {
    final armored = look.stage.abs() >= 2 || look.armor >= 0;
    tile(-4, -14, [
      '##########...',
      '#rsttutttt##.',
      '#rssttttutu#.',
      '.##rssttuts#.',
      '...###rsts#..',
      armored ? '.....#AGHB#..' : '.....#GBlB#..',
      armored ? '....#nGBa#...' : '....#mbbm#...',
      armored ? '...#nBGa#....' : '...#rltm#....',
      armored ? '...#aHBa#....' : '...#lmbb#....',
      '...#blml#....',
      '...#bmmmll##.',
      '...#blblmsll#',
      '...##AGG#####',
    ]);
  }

  void tunic(bool back) {
    tile(-9, -30, const [
      '.....#########',
      '...##rstrrssrs##',
      '..#tuusrsssrtupt#',
      '.#tuuttssrttupqp#',
      '.#uttstutttuupqff#',
      '..#tssrrsuttpfqpf#',
      '..#srrsttupfppqfm#',
      '..#rstuupcfppfmbb#',
      '...#ppqpcppfmblff#',
      '...#fppfqpmblpcf#',
      '...#ppqfmbbffpcf#',
      '...#pfmblfqfpfc#',
      '..#mlmbbpffpcfc#',
      '..#bBbblmmAGGBbb#',
      '..#mbmmbmbGHBGmb#',
      '..#kAAAAmmAGGBmk#',
      '..#cffpfpqqpfpcf#',
      '.#fpppfqpqppfpcc#',
      '#fpqpfqpqpfpfcccf#',
      '#GpffpqpGGBBA###',
      '.#AAGGBAA###',
    ]);
    if (look.gender == 1) {
      tile(-5, -27, const [
        'ppuu.....',
        'fqptt....',
        'fppqtt...',
        'cfpppqp..',
        'cfpqpp...',
        'fppfp....',
      ]);
    }
    if (back)
      tile(-7, -27, const [
        'aoyynoonnnno#',
        'aoyooonnnnon#',
        'aoyoonooyonn#',
        'anoonnooonaa#',
        'anonanoonaaa#',
        'annannnaaao#',
        'aaGnaaaaaoo#',
        '.aBGGGBBGGa#',
        '..aaaaaaa##',
      ]);
    if (look.stage.abs() >= 2 ||
        look.armor >= 0 ||
        look.outfit != _Livery.original) {
      tile(-7, -26, const [
        '#BHGGBBBBBGGGA#',
        '#noyyooononyya#',
        '#anyyoonnnnooa#',
        '#aonyoaHnnoona#',
        '.#aonBGWGBnon#',
        '.#BAoaaGaaoAB#',
        '..#GGBaaaBBG#',
        '..#naBHGHBan#',
        '..#BnooBooAB#',
      ]);
      if (look.armor >= 0) {
        final tone = [
          0xcbd0d7,
          0x72ed9e,
          0x7dcfff,
          0xc384ff,
          0xffac44,
          0xff6b77,
        ][look.armor];
        b.box(0, -22, 3, 1, tone);
        b.box(1, -23, 1, 3, tone);
        b.dot(1, -22, 0xfffbea);
      }
      tile(-8, -14, const [
        '..BGABBGAGGBABG.',
        '..onannoannnaao.',
        '.nonanooanonaano',
        '.BGnabGBaBGnaBGB',
        '.aBa.aBa.aBa.aBa',
      ]);
    }
    // Hood folds and the gold spiral brooch holding the cloak.
    tile(-9, -30, const [
      '...#onnnaaaaa#',
      '..#yzyonnoooyy#',
      '.#yyyoyzyyyyoo#',
      '#yoononooooonnn#',
      '#ononyBBHonnnaa#',
      '.#nnaBGGHGnaa##',
      '..##.HGoHG###',
      '.....BGGBA',
      '......AA.',
    ]);
  }

  void arm(int x, int y, {required bool near}) {
    final startX = near ? -7 : 7;
    const startY = -25;
    final elbowX = (x + startX) ~/ 2 + (near ? -2 : 0);
    final elbowY = math.max(-22, (y + startY) ~/ 2 + 2);
    // Staggered pixel clusters keep the upper arm, elbow and wrist separate.
    void span(int a, int b, int c, int d, String strip) {
      final count = math.max((d - b).abs(), (c - a).abs());
      for (int i = 0; i <= count; i++) {
        final u = i / math.max(1, count);
        final px = a + ((c - a) * u).round();
        final py = b + ((d - b) * u).round();
        if ((d - b).abs() >= (c - a).abs()) {
          tile(px - strip.length ~/ 2, py, [strip]);
        } else {
          for (int j = 0; j < strip.length; j++) {
            this.b.dot(px, py + j - strip.length ~/ 2, colors[strip[j]]!);
          }
        }
      }
    }

    span(startX, startY, elbowX, elbowY, near ? '#stutrs#' : '#rtuts#');
    span(elbowX, elbowY, x, y, near ? '#stts#' : '#rtts#');
    if (near) {
      tile(-11, -26, const [
        '..#tutts#',
        '.#tuuttr#',
        '.#uttuurs#',
        '#stttssr#',
        '#rrsstsr#',
      ]);
      if (look.stage != 0) tile(-11, -25, const ['..XW', '...X', '.XWX', '.X']);
    }
    if (look.stage.abs() >= 2 ||
        look.outfit != _Livery.original ||
        look.armor >= 0) {
      tile(startX - 5, -28, const [
        '...######',
        '..#BHGGGBA',
        '.#Gyyyoona#',
        '#Hyooynona#',
        '#GonnoGBAB#',
        'ABBGGBAA##',
        '.###aa#',
      ]);
    }
    tile(
      x - 3,
      y - 4,
      look.stage.abs() >= 2
          ? const ['#GHGBA#', '#aonyA#', '#noXna#', '#BGGBA#']
          : const ['#llbbm#', '#bmbbm#', '#HGBBm#', '#mmmrr#'],
    );
    tile(x - 3, y - 1, const ['#stutr#', '#tuuts#', '#sttsr#', '.#rrr#']);
  }
}
