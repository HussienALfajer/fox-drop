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
  bool thin = false,
}) => _Typed(
  text,
  (controller) => FoxPhoneField(
    controller: controller,
    label: 'رقم الهاتف',
    callingCode: length == 9 ? '963' : '90',
    countryLabel: 'الدولة: سوريا، +963. اضغط لتغييرها',
    onCountry: () {},
    length: length,
    thin: thin,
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
  ('بين حقول أخرى', _phone('', thin: true)),
]);

Widget _text(
  String text, {
  String label = 'الاسم',
  String? note,
  String? hint,
  String? error,
  bool busy = false,
  bool autofocus = false,
}) => _Typed(
  text,
  (controller) => FoxTextField(
    controller: controller,
    label: label,
    note: note,
    hint: hint,
    error: error,
    busy: busy,
    autofocus: autofocus,
  ),
);

Widget _date({String? value, String? error, bool enabled = true}) =>
    FoxPickField(
      label: 'تاريخ الميلاد',
      note: '(اختياري)',
      value: value,
      placeholder: 'اختر التاريخ',
      glyph: FoxGlyph.calendar,
      error: error,
      onPressed: enabled ? () {} : null,
    );

Widget textFieldPage(BuildContext context) => StatesPage([
  ('جرّبه', _text('', autofocus: true)),
  ('مكتوب', _text('ليان')),
  ('مع مثال', _text('', label: 'بالقرب من', hint: 'مثلاً: قرب جامع النور')),
  ('اختياري', _text('', label: 'الكنية', note: '(اختياري)')),
  ('خطأ', _text('الحلبي2', label: 'الكنية', error: 'حروف فقط')),
  ('يعمل الآن', _text('ليان', busy: true)),
  ('يفتح لوحة', _date()),
  ('فيه قيمة', _date(value: '15/03/1998')),
  ('قيمة مرفوضة', _date(value: '15/03/1998', error: 'تاريخ غير صحيح')),
]);

Widget _area(String text, {String? count, String? error}) => _Typed(
  text,
  (controller) => FoxTextArea(
    controller: controller,
    label: 'ملاحظة للمطعم',
    note: '(اختياري)',
    hint: 'مثلاً: بدون بصل',
    maxLength: 100,
    count: count,
    error: error,
  ),
);

Widget textAreaPage(BuildContext context) => StatesPage([
  ('جرّبه', _area('')),
  ('مكتوب', _area('بدون بصل', count: 'بقي 12 حرفاً')),
  ('خطأ', _area('اتصل بي 0944123456', error: 'لا تكتب أرقام هواتف')),
]);

Widget optionPage(BuildContext context) => const _Options();

class _Options extends StatefulWidget {
  const _Options();

  @override
  State<_Options> createState() => _OptionsState();
}

class _OptionsState extends State<_Options> {
  static const _names = ['وجبة لشخص', 'نصف كيلو', 'كيلو كامل'];

  int? _one;
  final _several = <int>{};

  Widget _list({required bool several}) => Column(
    children: [
      for (final (i, name) in _names.indexed)
        FoxOption(
          label: name,
          several: several,
          chosen: several ? _several.contains(i) : _one == i,
          price: i == 0 ? null : '\u2066+${i * 150} ₺\u2069',
          reason: i == 2 ? 'غير متوفر حالياً' : null,
          onPressed: i == 2
              ? null
              : () => setState(() {
                  if (!several) {
                    _one = i;
                  } else if (!_several.remove(i)) {
                    _several.add(i);
                  }
                }),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) => StatesPage([
    ('واحد منها', _list(several: false)),
    ('عدّة منها', _list(several: true)),
  ]);
}

Widget stepperPage(BuildContext context) => const _Counted();

class _Counted extends StatefulWidget {
  const _Counted();

  @override
  State<_Counted> createState() => _CountedState();
}

class _CountedState extends State<_Counted> {
  int _value = 1;
  int _small = 0;

  @override
  Widget build(BuildContext context) => StatesPage([
    (
      'جرّبه، من 1 إلى 5',
      Row(
        children: [
          FoxStepper(
            value: _value,
            spoken: 'الكمية $_value',
            lessLabel: 'أنقص الكمية',
            moreLabel: 'زد الكمية',
            onLess: _value > 1 ? () => setState(() => _value--) : null,
            onMore: _value < 5 ? () => setState(() => _value++) : null,
          ),
        ],
      ),
    ),
    (
      'على صف في القائمة، من 0 إلى 5',
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FoxStepper.small(
            value: _small,
            spoken: 'الكمية $_small',
            lessLabel: _small > 1 ? 'أنقص الكمية' : 'احذف الصنف',
            moreLabel: _small > 0 ? 'زد الكمية' : 'أضف الصنف',
            onLess: _small > 0 ? () => setState(() => _small--) : null,
            onMore: _small < 5 ? () => setState(() => _small++) : null,
          ),
        ],
      ),
    ),
  ]);
}

Widget choicePage(BuildContext context) => const _Choices();

class _Choices extends StatefulWidget {
  const _Choices();

  @override
  State<_Choices> createState() => _ChoicesState();
}

class _ChoicesState extends State<_Choices> {
  String? _chosen;
  String _name = 'home';
  bool _ticked = false;

  Widget _choice({String? chosen, String? error, bool busy = false}) =>
      FoxChoice(
        label: 'الجنس',
        options: const [('m', 'ذكر'), ('f', 'أنثى')],
        chosen: chosen,
        error: error,
        busy: busy,
        onChosen: (value) => setState(() => _chosen = value),
      );

  Widget _names() => FoxChoice(
    label: 'اسم العنوان',
    options: const [
      ('home', 'البيت'),
      ('work', 'العمل'),
      ('family', 'الأهل'),
      ('other', 'آخر'),
    ],
    glyph: (value) => switch (value) {
      'home' => FoxGlyph.home,
      'work' => FoxGlyph.work,
      'family' => FoxGlyph.family,
      _ => FoxGlyph.pin,
    },
    perRow: 2,
    chosen: _name,
    onChosen: (value) => setState(() => _name = value),
  );

  Widget _tick({required bool ticked, String? error, bool busy = false}) =>
      FoxTick(
        label: 'أوافق على الشروط وسياسة الخصوصية',
        ticked: ticked,
        error: error,
        busy: busy,
        onChanged: (value) => setState(() => _ticked = value),
      );

  @override
  Widget build(BuildContext context) => StatesPage([
    ('جرّبه', _choice(chosen: _chosen)),
    ('خطأ', _choice(error: 'اختر الجنس')),
    ('يعمل الآن', _choice(chosen: 'f', busy: true)),
    ('بأيقونات، اثنتان في الصف', _names()),
    ('جرّبه', _tick(ticked: _ticked)),
    ('خطأ', _tick(ticked: false, error: 'وافق على الشروط')),
    ('يعمل الآن', _tick(ticked: true, busy: true)),
  ]);
}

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
