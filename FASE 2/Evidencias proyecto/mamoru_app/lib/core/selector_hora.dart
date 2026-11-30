import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const Color _rosa = Colors.pink;

/// Selector de hora en rueda, con fondo blanco.
/// - Se gira hacia arriba o abajo para elegir.
/// - Al tocar las horas o los minutos se pueden escribir a mano.
/// - Respeta el formato de 12 o 24 horas configurado en el celular.
Future<TimeOfDay?> mostrarSelectorHora(
  BuildContext context, {
  TimeOfDay? inicial,
}) {
  final base = inicial ?? TimeOfDay.now();
  final usa24h = MediaQuery.of(context).alwaysUse24HourFormat;

  return showModalBottomSheet<TimeOfDay>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _HojaSelectorHora(inicial: base, usa24h: usa24h),
  );
}

class _HojaSelectorHora extends StatefulWidget {
  final TimeOfDay inicial;
  final bool usa24h;

  const _HojaSelectorHora({required this.inicial, required this.usa24h});

  @override
  State<_HojaSelectorHora> createState() => _HojaSelectorHoraState();
}

class _HojaSelectorHoraState extends State<_HojaSelectorHora> {
  late int _hora; // siempre de 0 a 23
  late int _minuto;

  @override
  void initState() {
    super.initState();
    _hora = widget.inicial.hour;
    _minuto = widget.inicial.minute;
  }

  String _dos(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final hora12 = _hora % 12 == 0 ? 12 : _hora % 12;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Seleccionar hora',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Gira para elegir, o toca la hora o los minutos para escribirlos',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 190,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Franja que marca el valor elegido.
                    Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: _rosa.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 84,
                          child: widget.usa24h
                              ? _Rueda(
                                  minimo: 0,
                                  maximo: 23,
                                  valor: _hora,
                                  formato: _dos,
                                  circular: true,
                                  editable: true,
                                  onCambio: (v) => setState(() => _hora = v),
                                )
                              : _Rueda(
                                  minimo: 1,
                                  maximo: 12,
                                  valor: hora12,
                                  formato: (v) => v.toString(),
                                  circular: true,
                                  editable: true,
                                  onCambio: (v) => setState(() {
                                    _hora = (v % 12) + (_hora >= 12 ? 12 : 0);
                                  }),
                                ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            ':',
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.bold,
                              color: _rosa,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 84,
                          child: _Rueda(
                            minimo: 0,
                            maximo: 59,
                            valor: _minuto,
                            formato: _dos,
                            circular: true,
                            editable: true,
                            onCambio: (v) => setState(() => _minuto = v),
                          ),
                        ),
                        if (!widget.usa24h) ...[
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 70,
                            child: _Rueda(
                              minimo: 0,
                              maximo: 1,
                              valor: _hora >= 12 ? 1 : 0,
                              formato: (v) => v == 0 ? 'AM' : 'PM',
                              circular: false,
                              editable: false,
                              onCambio: (v) => setState(() {
                                _hora = (_hora % 12) + (v == 1 ? 12 : 0);
                              }),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.black54,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(
                        TimeOfDay(hour: _hora, minute: _minuto),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _rosa,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Aceptar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Una rueda numérica. Se gira o, si es editable, se toca para escribir el valor.
class _Rueda extends StatefulWidget {
  final int minimo;
  final int maximo;
  final int valor;
  final String Function(int) formato;
  final bool circular;
  final bool editable;
  final ValueChanged<int> onCambio;

  const _Rueda({
    required this.minimo,
    required this.maximo,
    required this.valor,
    required this.formato,
    required this.circular,
    required this.editable,
    required this.onCambio,
  });

  @override
  State<_Rueda> createState() => _RuedaState();
}

class _RuedaState extends State<_Rueda> {
  late final FixedExtentScrollController _ctrl;
  final TextEditingController _texto = TextEditingController();
  final FocusNode _foco = FocusNode();
  bool _editando = false;
  late int _valorActual;

  int get _cantidad => widget.maximo - widget.minimo + 1;

  @override
  void initState() {
    super.initState();
    _valorActual = widget.valor;
    _ctrl = FixedExtentScrollController(
      initialItem: _valorActual - widget.minimo,
    );
    _foco.addListener(() {
      if (!_foco.hasFocus && _editando) _terminarEdicion();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _texto.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _empezarEdicion() {
    setState(() {
      _editando = true;
      _texto.text = widget.formato(_valorActual);
      _texto.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _texto.text.length,
      );
    });
    _foco.requestFocus();
  }

  void _terminarEdicion() {
    if (!_editando) return;
    setState(() => _editando = false);
    _ctrl.jumpToItem(_valorActual - widget.minimo);
  }

  void _alEscribir(String texto) {
    final n = int.tryParse(texto);
    if (n == null || n < widget.minimo || n > widget.maximo) return;
    setState(() => _valorActual = n);
    widget.onCambio(n);
  }

  @override
  Widget build(BuildContext context) {
    final hijos = List<Widget>.generate(_cantidad, (i) {
      final v = widget.minimo + i;
      final elegido = v == _valorActual;
      return Center(
        child: Text(
          widget.formato(v),
          style: TextStyle(
            fontSize: elegido ? 34 : 24,
            fontWeight: elegido ? FontWeight.bold : FontWeight.normal,
            color: elegido ? _rosa : Colors.black38,
          ),
        ),
      );
    });

    return Stack(
      alignment: Alignment.center,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.editable ? _empezarEdicion : null,
          child: ListWheelScrollView.useDelegate(
            controller: _ctrl,
            itemExtent: 52,
            diameterRatio: 1.7,
            perspective: 0.003,
            overAndUnderCenterOpacity: 0.55,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (i) {
              final v = widget.minimo + (i % _cantidad);
              if (v == _valorActual) return;
              HapticFeedback.selectionClick();
              setState(() => _valorActual = v);
              widget.onCambio(v);
            },
            childDelegate: widget.circular
                ? ListWheelChildLoopingListDelegate(children: hijos)
                : ListWheelChildListDelegate(children: hijos),
          ),
        ),
        if (_editando)
          Positioned.fill(
            child: Container(
              color: Colors.white,
              alignment: Alignment.center,
              child: SizedBox(
                width: 64,
                child: TextField(
                  controller: _texto,
                  focusNode: _foco,
                  autofocus: true,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    color: _rosa,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: _rosa, width: 2),
                    ),
                  ),
                  onChanged: _alEscribir,
                  onSubmitted: (_) => _terminarEdicion(),
                ),
              ),
            ),
          ),
      ],
    );
  }
}