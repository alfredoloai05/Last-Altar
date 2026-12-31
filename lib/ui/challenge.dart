import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;
import '../game/simulation.dart';
import 'hud_kit.dart';
import 'kit.dart';

class CopyChallenge extends StatefulWidget {
  const CopyChallenge(this.challenge, {super.key});
  final AltarChallenge challenge;
  @override
  State<CopyChallenge> createState() => _CopyChallengeState();
}

class _CopyChallengeState extends State<CopyChallenge> {
  String action = 'Copiar reto';
  Future<void> copy() async {
    try {
      await Clipboard.setData(ClipboardData(text: widget.challenge.code));
      if (mounted) setState(() => action = 'Reto copiado');
    } catch (_) {
      if (mounted) setState(() => action = 'Reintentar copia');
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(widget.challenge.code, style: hudLetter(17, hudCyan, true)),
      ),
      const SizedBox(height: 3),
      HudAction(action, Icons.copy, copy),
    ],
  );
}

class OpenChallenge extends StatefulWidget {
  const OpenChallenge(this.slot, this.close, this.start, {super.key});
  final int slot;
  final VoidCallback close;
  final ValueChanged<Simulation> start;
  @override
  State<OpenChallenge> createState() => _OpenChallengeState();
}

class _OpenChallengeState extends State<OpenChallenge> {
  AltarChallenge? parsed;
  bool invalid = false;
  @override
  Widget build(BuildContext context) => Tablet(
    'Jugar un reto',
    widget.close,
    SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Campaña ${widget.slot} · Pega el código de otra partida. Empiezas desde cero con la espada inicial, sin importar nombres ni progresos.',
            style: small,
          ),
          const SizedBox(height: 8),
          TextField(
            maxLength: 32,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.characters,
            style: hudLetter(17, hudCream, true),
            decoration: const InputDecoration(
              labelText: 'Código del reto',
              hintText: 'LA1-…',
              counterText: '',
              border: OutlineInputBorder(),
            ),
            onChanged: (raw) => setState(() {
              parsed = AltarChallenge.parse(raw);
              invalid = raw.trim().isNotEmpty && parsed == null;
            }),
          ),
          const SizedBox(height: 8),
          if (invalid)
            Text(
              'Revisa el código y la versión del juego. El espacio sigue libre.',
              style: hudLetter(14, hudRose),
            ),
          if (parsed case final value?)
            Text(
              '${value.difficulty}  ·  Semilla ${value.seed}  ·  Mundo v${value.revision}',
              style: hudLetter(15, hudCyan, true),
            ),
        ],
      ),
    ),
    footer: HudAction(
      'Comenzar reto',
      Icons.flag,
      parsed == null ? null : () => widget.start(parsed!.start()),
      emphasis: parsed != null,
    ),
    width: 520,
  );
}
