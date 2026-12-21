const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const { render, generate } = require('./sfcheck-generate.cjs');

test('rejects reserved class names regardless of case but allows contextual keywords', () => {
    for (const name of ['class', 'PUBLIC', 'sObject', 'TrIgGeR', 'while']) {
        assert.throws(() => render('case\na', name, 'QuotesTest'), /Reserved/);
        assert.throws(() => render('case\na', 'Pricing', name), /Reserved/);
    }
    assert.match(render('case\nclass', 'Before', 'After'), /test_class/);
});

test('names are stable across reordering and preserve original case IDs', () => {
    const output = render('case,value\r\n001,secret\r\nA-b,2\r\n', 'Pricing', 'QuotesTest');
    assert.match(output, /void test_001\(\)/);
    assert.match(output, /Pricing\.runCase\('A-b'\)/);
    assert.doesNotMatch(output, /secret/);
    assert.match(render('case\nA-b\n001', 'Pricing', 'QuotesTest'), /void test_A_b\(\)/);
});

test('rejects ambiguous Apex names, malformed input and code in labels', () => {
    for (const csv of ['case', 'case\na\nA', 'case\na-b\na_b', 'case\na\na',
        'case\na\'b', 'case,x\na', 'case,x\na,', 'case,x,x\na,b,c', 'case\na__b',
        'case\n' + 'x'.repeat(36)]) {
        assert.throws(() => render(csv, 'Pricing', 'QuotesTest'), undefined, csv);
    }
    assert.throws(() => render('case\na', 'Bad.Name', 'QuotesTest'));
    assert.throws(() => render('case\na', 'QuotesTest', 'quotestest'));
});

test('check mode detects drift without writes and protects handwritten files', t => {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'sfcheck-cases-'));
    t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
    const table = path.join(dir, 'table.resource');
    const cls = path.join(dir, 'QuotesTest.cls');
    const args = [table, 'Pricing', cls];
    fs.writeFileSync(table, 'case\na');
    assert.throws(() => generate(['--check', ...args]), /Regenerate/);
    assert.equal(fs.existsSync(cls), false);
    generate(args);
    generate(['--check', ...args]);
    fs.writeFileSync(table, 'case\nb');
    assert.throws(() => generate(['--check', ...args]), /Regenerate/);
    assert.match(fs.readFileSync(cls, 'utf8'), /test_a/);
    fs.writeFileSync(cls + '-meta.xml', 'custom');
    assert.throws(() => generate(args), /Refusing/);
    assert.match(fs.readFileSync(cls, 'utf8'), /test_a/);
    fs.writeFileSync(cls, 'handwritten');
    assert.throws(() => generate(args), /Refusing/);
});
