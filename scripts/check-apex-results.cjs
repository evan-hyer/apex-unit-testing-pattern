'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');

function checkSuite(result, csv) {
    assert.equal(result.status, 'Succeeded');
    assert.equal(result.numberTestErrors, 0);
    const passed = result.details.runTestResult.successes;
    for (const name of ['SfCheckTest', 'RelayContractTest', 'RenewalFixtureTest', 'CacheContractTest']) {
        assert.ok(passed.some(test => test.name === name), 'Missing test class: ' + name);
    }
    // Verify the actual Salesforce results against the resource, independently of generation.
    const names = csv.trimEnd().split(/\r?\n/).slice(1)
        .map(row => 'test_' + row.split(',')[0].replaceAll('-', '_'));
    assert.ok(names.length, 'Expected Relay cases');
    const actual = passed.filter(test => test.name === 'RelayCasesTest').map(test => test.methodName);
    assert.deepEqual(actual.sort(), names.sort(), 'Missing or unexpected Relay test methods');
    return names.includes('test_four_hours') ? 'test_four_hours' : names[0];
}

function checkBudgetFailures(result) {
    assert.equal(result.checkOnly, true);
    assert.equal(result.status, 'Failed');
    assert.equal(result.numberComponentErrors, 0);
    const run = result.details.runTestResult;
    const expected = {
        overQueries: 'SOQL',
        overChildQueries: 'Child relationship queries',
        overWrites: 'DML',
        overCalls: 'Callouts',
    };
    assert.equal(run.numTestsRun, Object.keys(expected).length);
    assert.deepEqual(run.failures.map(test => test.methodName).sort(), Object.keys(expected).sort());
    for (const test of run.failures) {
        assert.equal(test.name, 'SfBudgetProbe');
        assert.equal(test.message,
            'System.AssertException: Assertion Failed: ' + expected[test.methodName] + ' used 1, allowed 0');
    }
}

if (require.main === module) {
    const [mode, file] = process.argv.slice(2);
    const { result } = JSON.parse(fs.readFileSync(file, 'utf8'));
    if (mode === 'budget') checkBudgetFailures(result);
    else {
        assert.equal(mode, 'suite');
        const csv = fs.readFileSync('examples/main/default/staticresources/RelayExamples.resource', 'utf8');
        console.log(checkSuite(result, csv));
    }
}

module.exports = { checkSuite, checkBudgetFailures };
