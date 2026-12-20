# @evan-hyer/lwc-jest

Companion helpers for Salesforce Lightning Web Components. Keep your existing Salesforce Jest runner, config and mocks. Importing the module registers nothing.

```sh
npm install --save-dev @evan-hyer/lwc-jest
```

Use an existing Salesforce DX project with `@salesforce/sfdx-lwc-jest` 7.9.0 or 8.0.2. Try a single test with an isolated fixture first.

```js
import { jsonFixture } from '@evan-hyer/lwc-jest';

const quote = jsonFixture({ lines: [{ cents: 10000 }] });
it('keeps the original quote for the next case', () => {
    const discounted = quote();
    discounted.lines[0].cents = 9000;
    expect(quote().lines[0].cents).toBe(10000);
});
```

In a test or a file appended to setupFilesAfterEnv, register the matchers and cleanup.

```js
import { cleanup, matchers } from '@evan-hyer/lwc-jest';
expect.extend(matchers);
afterEach(cleanup);
```

## Check a request while it is pending

In a test with a mocked Apex method named quote and the Summit QuotePreview component, hold the first response while the user clicks again.

```js
import { mount, capture, deferred, waitFor } from '@evan-hyer/lwc-jest';

it('submits once', async () => {
    const pending = deferred();
    quote.mockReturnValueOnce(pending.promise);
    const el = mount('c-quote-preview', QuotePreview);
    const events = capture(el, 'quotepreviewed');
    const button = el.shadowRoot.querySelector('lightning-button');
    button.click();
    button.click();
    expect(quote).toHaveBeenCalledTimes(1);
    pending.resolve(90);
    await waitFor(() => expect(events).toHaveEmittedTimes(1));
});
```

- `mount(tag, Component, props?, parent?)` sets public props before connecting. `cleanup()` detaches captured listeners and removes owned elements. Reset your own mocks and timers separately.
- `change(input, value)` assigns checked for Booleans and value otherwise, then dispatches a bubbling change event.
- `capture(target, name)` returns events and stop(). Check event detail and order from the array. For typed custom events use `capture<CustomEvent<{ cents: number }>>(el, 'quote')`.
- `waitFor(check, turns = 20)` retries a synchronous assertion over bounded microtasks. Drive timers, settle deferred promises and perform actions outside the callback. It cannot wait for network I/O.
- `expect(adapter).toHaveWireConfig(expected)` compares the last configuration of a Salesforce wire test adapter. Use the adapter's emit and error methods directly.
- `jsonFixture(template)` snapshots JSON-compatible data and returns a fresh-copy factory. Use ordinary builders for dates, callbacks or cyclic objects.
- `cases(text, header, integerColumns, booleanColumns)` reads named unquoted rows for it.each. Use unique case IDs, signed 32-bit canonical integers and lowercase true or false. No quotes, empty cells or surrounding spaces.

See the [executable Relay and wire examples](https://github.com/evan-hyer/apex-unit-testing-pattern/tree/main/examples/main/default/lwc). The mock verifies client behavior. Run Apex separately to verify the underlying policy.
