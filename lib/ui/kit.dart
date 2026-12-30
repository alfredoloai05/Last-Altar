import 'package:material_ui/material_ui.dart';

import 'bronze.dart';
import 'relics.dart';

const ink = Color(0xff091426),
    gold = Color(0xfff4d58a),
    pearl = Color(0xfff3ead6),
    muted = Color(0xffb3c4d8);
TextStyle book(double size, [Color color = gold]) => TextStyle(
  fontFamily: 'Myth',
  fontSize: size,
  color: color,
  fontWeight: FontWeight.w600,
  height: 1.13,
);
const small = TextStyle(fontSize: 13, color: muted, height: 1.35);

class Rune extends StatelessWidget {
  const Rune(
    this.label,
    this.action, {
    super.key,
    this.icon,
    this.art,
    this.height = 42,
    this.fontSize = 14,
    this.lit = false,
    this.width,
  });
  final String label;
  final VoidCallback? action;
  final IconData? icon;
  final Widget? art;
  final double height, fontSize;
  final bool lit;
  final double? width;
  @override
  Widget build(BuildContext context) {
    final color = lit ? ink : gold;
    return SizedBox(
      width: width,
      height: height,
      child: BronzeButton(
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null || art != null) ...[
                art ?? Icon(icon, color: color, size: 19),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: TextStyle(
                  color: color,
                  letterSpacing: .25,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        action,
        lit: lit,
        inset: const EdgeInsets.symmetric(horizontal: 12),
      ),
    );
  }
}

class Tablet extends StatelessWidget {
  const Tablet(
    this.title,
    this.back,
    this.body, {
    super.key,
    this.width = 770,
    this.footer,
  });
  final String title;
  final VoidCallback? back;
  final Widget body;
  final Widget? footer;
  final double width;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xaa010817),
    child: SafeArea(
      minimum: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width, maxHeight: 565),
          child: Bronze(
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Sigil(switch (title) {
                      'Tus campañas' => 'library',
                      'Crea tu héroe' => 'helmet',
                      'Legado de los mundos' => 'trophy',
                      'Ajustes' => 'gear',
                      'El precio del Vacío' => 'ritual',
                      'La caravana' || 'El mercader de reliquias' => 'market',
                      'Pausa' => 'clock',
                      'El altar ha caído' => 'altar',
                      _ => 'scroll',
                    }, size: 32),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            title,
                            style: book(25),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                    if (back != null)
                      IconButton(
                        onPressed: back,
                        icon: const Icon(Icons.close, color: gold),
                        tooltip: 'Volver',
                      )
                    else
                      const SizedBox(height: 47),
                  ],
                ),
                const Divider(height: 1, color: Color(0x887e6a44)),
                const SizedBox(height: 9),
                Flexible(child: body),
                if (footer != null) ...[const SizedBox(height: 8), footer!],
              ],
            ),
            panel: true,
            inset: const EdgeInsets.fromLTRB(18, 5, 16, 14),
          ),
        ),
      ),
    ),
  );
}

class ListEntry extends StatelessWidget {
  const ListEntry(this.title, this.detail, this.control, {super.key});
  final String title, detail;
  final Widget control;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  color: pearl,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (detail.isNotEmpty) Text(detail, style: small),
            ],
          ),
        ),
        const SizedBox(width: 14),
        control,
      ],
    ),
  );
}
