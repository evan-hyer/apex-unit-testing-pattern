const { test } = require('node:test');
const assert = require('node:assert/strict');
const { cases, jsonFixture, waitFor, deferred } = require('@evan-hyer/lwc-jest');
const parse = (data) => cases(data, 'case,n,b', ['n'], ['b']);
test('converts Salesforce integer and Boolean columns', () => {
    assert.deepEqual(parse('case,n,b\r\nx,-5,false\r\n'), [{ case: 'x', n: -5, b: false }]);
});
test('rejects malformed tables before dispatch', () => {
    for (const row of [
        '',
        'bad',
        'a,1,true\na,2,false',
        'a,1,TRUE',
        'a,01,true',
        'a,1,true,',
        '"a",1,false',
        'a,2147483648,false',
    ]) {
        assert.throws(() => parse('case,n,b\n' + row), Error, row);
    }
});
test('isolates mutable nested fixtures', () => {
    const make = jsonFixture({ lines: [{ cents: 10000 }] });
    make().lines[0].cents = 0;
    assert.equal(make().lines[0].cents, 10000);
});
test('preserves string IDs and rejects padded column names', () => {
    assert.equal(parse('case,n,b\n001,1,false')[0].case, '001');
    assert.throws(() => cases('case,n\n1,2', 'case,n', ['case']), /schema/);
    assert.throws(() => cases('case,n\nfalse,2', 'case,n', [], ['case']), /schema/);
    assert.throws(() => cases('case, n\nx,2', 'case, n'), /schema/);
});
test('bounds microtask waits and preserves the last failure', async () => {
    let calls = 0;
    await assert.rejects(
        waitFor(() => {
            throw Error('turn ' + ++calls);
        }, 3),
        /turn 3/,
    );
    await assert.rejects(
        waitFor(() => false, 1),
        /false/,
    );
    await assert.rejects(
        waitFor(async () => true),
        /synchronous/,
    );
    const pending = deferred();
    pending.reject(Error('offline'));
    await assert.rejects(pending.promise, /offline/);
});
test('retries a transient missing node but reports a persistent TypeError', async () => {
    let node = null;
    Promise.resolve().then(() =>
        Promise.resolve().then(() => {
            node = { value: 90 };
        }),
    );
    await waitFor(() => assert.equal(node.value, 90));
    await assert.rejects(
        waitFor(() => {
            throw new TypeError('missing node');
        }, 2),
        /missing node/,
    );
});
