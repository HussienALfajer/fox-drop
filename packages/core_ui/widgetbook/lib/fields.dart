import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'page.dart';

/// Holds the text of a field that can be tried.
class _Typed extends StatefulWidget {
  const _Typed(this.text, this.builder);

  final String text;
  final Widget Function(TextEditingController controller) builder;

  @override
  State<_Typed> createState() => _TypedState();
}

class _TypedState extends State<_Typed> {
  late final _controller = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) => widget.builder(_controller),
  );
}

Widget _phone(
  String text, {
  int length = 9,
  bool bad = false,
  bool busy = false,
  bool autofocus = false,
}) => _Typed(
  text,
  (controller) => FoxPhoneField(
    controller: controller,
    label: 'رقم الهاتف',
    callingCode: length == 9 ? '963' : '90',
    countryLabel: 'الدولة: سوريا، +963. اضغط لتغييرها',
    onCountry: () {},
    length: length,
    bad: bad,
    busy: busy,
    autofocus: autofocus,
    complete:
        !bad &&
        controller.text.replaceFirst(RegExp('^0'), '').length == length &&
        !controller.text.startsWith('+'),
  ),
);

Widget phoneFieldPage(BuildContext context) => StatesPage([
  ('فارغ، جرّبه', _phone('', autofocus: true)),
  ('أثناء الكتابة', _phone('944123')),
  ('بصفر في أوله', _phone('0944123')),
  ('خطأ', _phone('944123', bad: true)),
  ('مكتمل', _phone('944123456')),
  ('يعمل الآن', _phone('944123456', busy: true)),
  ('تركيا', _phone('5321234567', length: 10)),
  ('رقم دولي طويل', _phone('+491512345678901')),
]);

Widget _code(
  String text, {
  FoxCodeState state = FoxCodeState.open,
  bool autofocus = false,
}) => _Typed(
  text,
  (controller) => FoxCodeField(
    controller: controller,
    label: 'الرمز',
    state: state,
    autofocus: autofocus,
  ),
);

Widget codeFieldPage(BuildContext context) => StatesPage([
  ('جرّبه', _code('48', autofocus: true)),
  ('فارغ', _code('')),
  ('يتحقق', _code('482913', state: FoxCodeState.busy)),
  ('خطأ', _code('482911', state: FoxCodeState.bad)),
  ('خطأ بعد مسحه', _code('', state: FoxCodeState.bad)),
  ('مغلق', _code('', state: FoxCodeState.closed)),
]);
