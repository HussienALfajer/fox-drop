import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import { designedFiles, rawValues } from './raw-values.mjs';

const found = (dart) => rawValues(dart).map((each) => each.text);

describe('rawValues', () => {
  it('refuses a raw colour', () => {
    assert.equal(found('final c = Color(0xffff6e31);').length, 1);
    assert.equal(found('final c = const Color.fromARGB(255, 1, 2, 3);').length, 1);
    assert.equal(found('color: Colors.white,').length, 1);
    assert.equal(found('color: CupertinoColors.systemRed,').length, 1);
    assert.equal(found('codes.map(Color.new)').length, 1);
    assert.equal(found('HSLColor.fromAHSL(1, 20, 1, 0.5).toColor()').length, 1);
    assert.equal(found('HSVColor.fromAHSV(1, 20, 1, 0.5).toColor()').length, 1);
  });

  it('refuses a raw size on either side of a choice', () => {
    for (const line of [
      'SizedBox(width: wide ? 200 : 100)',
      'SizedBox(width: wide ? 200 : FoxSize.touch)',
      'SizedBox(width: wide ? FoxSize.touch : 100)',
      'FoxType.body.copyWith(fontSize: big ? 20 : 17)',
      'const p = EdgeInsets.all(big ? 16 : 12);',
      'BorderRadius.circular(big ? FoxRadius.full : 12)',
    ])
      assert.equal(found(line).length, 1, line);
    assert.deepEqual(found('SizedBox(width: wide ? 0 : FoxSize.touch)'), []);
    assert.deepEqual(found('SizedBox(width: wide ? FoxSize.touch : 0)'), []);
  });

  it('refuses a raw size', () => {
    for (const line of [
      'SizedBox(height: 12)',
      'SizedBox(width: 12.5)',
      'SizedBox.square(dimension: 48)',
      'EdgeInsets.all(16)',
      'EdgeInsetsDirectional.only(start: 8)',
      'EdgeInsetsDirectional.fromSTEB(0, 4, 0, 0)',
      'BorderRadius.circular(24)',
      'Radius.circular(24)',
      'Border.all(width: 2)',
      'Row(spacing: 6)',
      'Size(48, 48)',
      'Size.square(48)',
      'BoxConstraints(minHeight: 48)',
      'IconButton(iconSize: 24)',
      'EdgeInsets.symmetric(\n  horizontal: 16,\n)',
    ])
      assert.equal(found(line).length, 1, line);
  });

  it('refuses a raw text style', () => {
    assert.equal(found('style: TextStyle(color: colors.text)').length, 1);
    assert.equal(found('FoxType.body.copyWith(fontSize: 17)').length, 1);
    assert.equal(found('FoxType.body.copyWith(fontWeight: FontWeight.w700)').length, 1);
    assert.equal(found('FoxType.body.copyWith(letterSpacing: 1.2)').length, 1);
  });

  it('passes what comes from the tokens, and zero', () => {
    assert.deepEqual(
      found(`
        final colors = Theme.of(context).extension<FoxColors>()!;
        Container(
          height: FoxSize.main,
          width: double.infinity,
          padding: const EdgeInsetsDirectional.only(start: FoxSpace.lg, end: 0),
          constraints: const BoxConstraints(minHeight: FoxSize.touch, minWidth: 0),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(FoxRadius.full),
            border: Border.all(color: colors.line, width: FoxStroke.thin),
          ),
          child: Text(label, style: FoxType.name.copyWith(color: colors.text, fontWeight: FoxType.bold)),
        );
        const Size.square(FoxSize.icon);
        Size.zero;
      `),
      [],
    );
  });

  it('reads code only, not comments or strings, and names the line', () => {
    assert.deepEqual(
      found("// SizedBox(height: 12)\n/// Color(0xff000000)\n/* width: 3 */\nf('width: 3');"),
      [],
    );
    assert.deepEqual(
      rawValues('final a = 1;\n\nSizedBox(height: 12);').map((each) => each.line),
      [3],
    );
  });
});

describe('designedFiles', () => {
  it('covers the shared components and leaves the generated tokens out', () => {
    const files = designedFiles();
    assert.ok(files.includes('packages/core_ui/lib/src/theme.dart'), files.join(' '));
    assert.ok(files.every((file) => file.endsWith('.dart') && !file.includes('/generated/')));
  });

  it('covers a designed file of a folder that is not', () => {
    const files = designedFiles().filter((file) => file.includes('/browsing/'));
    assert.ok(files.includes('apps/customer/lib/src/browsing/category_row.dart'), files.join(' '));
    assert.ok(!files.includes('apps/customer/lib/src/browsing/price_report_screen.dart'));
    // Each file named is there.
    assert.equal(files.length, 10);
  });
});
