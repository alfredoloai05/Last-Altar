import 'package:material_ui/material_ui.dart';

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
    this.lit = false,
    this.width,
  });
  final String label;
  final VoidCallback? action;
  final IconData? icon;
  final bool lit;
  final double? width;
  @override
  Widget build(BuildContext context) {
    final color = lit ? ink : gold;
    return SizedBox(
      width: width,
      child: TextButton(
        onPressed: action,
        style: TextButton.styleFrom(
          foregroundColor: color,
          backgroundColor: lit ? gold : const Color(0xdc10223a),
          minimumSize: const Size(44, 42),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          side: BorderSide(
            color: lit ? const Color(0xffffedbb) : const Color(0x887a8fa8),
          ),
          shape: const BeveledRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(7)),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 19),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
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
    color: const Color(0x9d010817),
    child: SafeArea(
      child: Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: width, maxHeight: 565),
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          padding: const EdgeInsets.fromLTRB(18, 5, 14, 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xfa162c46), Color(0xfc081322)],
            ),
            border: Border.all(color: const Color(0xb8dcb976)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.diamond_outlined, color: gold, size: 17),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      title,
                      style: book(25),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
              const Divider(height: 1, color: Color(0x6693a6be)),
              const SizedBox(height: 9),
              Flexible(child: body),
              if (footer != null) ...[const SizedBox(height: 8), footer!],
            ],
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
