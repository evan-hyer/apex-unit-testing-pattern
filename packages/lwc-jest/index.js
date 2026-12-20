'use strict';

const mounted = new Set();
const listeners = new Set();

function mount(tag, component, props = {}, parent = document.body) {
    const { createElement } = require('lwc');
    const element = createElement(tag, { is: component });
    Object.assign(element, props);
    mounted.add(element);
    parent.appendChild(element);
    return element;
}

function capture(target, name) {
    const events = [];
    const handler = (event) => events.push(event);
    const stop = () => {
        target.removeEventListener(name, handler);
        listeners.delete(stop);
    };
    target.addEventListener(name, handler);
    listeners.add(stop);
    return { name, events, stop };
}

function cleanup() {
    for (const stop of listeners) stop();
    for (const node of mounted) node.remove();
    mounted.clear();
}

function change(input, value) {
    input[typeof value === 'boolean' ? 'checked' : 'value'] = value;
    input.dispatchEvent(new CustomEvent('change', { bubbles: true, composed: true }));
}

function deferred() {
    let resolve, reject;
    const promise = new Promise((yes, no) => {
        resolve = yes;
        reject = no;
    });
    return { promise, resolve, reject };
}

// Microtask-only polling for LWC renders. Drive timers and external I/O explicitly.
async function waitFor(check, turns = 20) {
    if (!Number.isSafeInteger(turns) || turns < 1) throw new RangeError('Expected positive turns');
    for (let i = 0; i < turns; i++) {
        await Promise.resolve();
        let result;
        try {
            result = check();
            if (result === false) throw new Error('Condition returned false');
        } catch (error) {
            if (i === turns - 1) throw error;
            continue;
        }
        if (result && typeof result.then === 'function') {
            // Consume a rejected result so the API error is the only failure.
            Promise.resolve(result).catch(() => {});
            throw new TypeError('Use a synchronous assertion');
        }
        return;
    }
}

function jsonFixture(template) {
    const text = JSON.stringify(template);
    return () => JSON.parse(text);
}

function cases(csv, header, numbers = [], flags = []) {
    if (csv.includes('"')) throw new Error('Expected unquoted rows');
    const [first, ...lines] = csv.replace(/\r\n/g, '\n').replace(/\n+$/, '').split('\n');
    const keys = header.split(',');
    if (
        first !== header ||
        !lines.length ||
        keys[0] !== 'case' ||
        keys.some((k) => !k.trim() || k !== k.trim()) ||
        new Set(keys).size !== keys.length ||
        numbers.includes('case') ||
        flags.includes('case') ||
        [...numbers, ...flags].some((k) => !keys.includes(k))
    )
        throw new Error('Invalid schema or no data');
    const seen = new Set();
    return lines.map((line, i) => {
        const values = line.split(',');
        if (values.length !== keys.length || seen.has(values[0]))
            throw new Error('Invalid width or duplicate ID at line ' + (i + 2));
        seen.add(values[0]);
        return Object.fromEntries(
            keys.map((key, j) => {
                const value = values[j];
                const invalid = () => {
                    throw new Error('Invalid ' + key + ' at line ' + (i + 2));
                };
                if (!value || value !== value.trim()) invalid();
                if (flags.includes(key)) {
                    if (!['true', 'false'].includes(value) || numbers.includes(key)) invalid();
                    return [key, value === 'true'];
                }
                if (numbers.includes(key)) {
                    const n = Number(value);
                    if (
                        !Number.isInteger(n) ||
                        n < -2147483648 ||
                        n > 2147483647 ||
                        String(n) !== value
                    )
                        invalid();
                    return [key, n];
                }
                return [key, value];
            }),
        );
    });
}

const matchers = {
    toHaveEmittedTimes(received, expected) {
        if (!Array.isArray(received?.events) || !Number.isSafeInteger(expected) || expected < 0)
            throw new TypeError('Expected a capture and a nonnegative count');
        const count = received.events.length;
        return {
            pass: count === expected,
            message: () =>
                received.name +
                ' expected ' +
                (this.isNot ? 'not ' : '') +
                expected +
                ' events, received ' +
                count,
        };
    },
    toHaveWireConfig(adapter, expected) {
        const actual = adapter.getLastConfig();
        return {
            pass: this.equals(actual, expected, this.customTesters, true),
            message: () =>
                'Expected wire config ' +
                (this.isNot ? 'not ' : '') +
                this.utils.printExpected(expected) +
                ', received ' +
                this.utils.printReceived(actual),
        };
    },
};

module.exports = {
    mount,
    capture,
    cleanup,
    change,
    deferred,
    waitFor,
    jsonFixture,
    cases,
    matchers,
};
