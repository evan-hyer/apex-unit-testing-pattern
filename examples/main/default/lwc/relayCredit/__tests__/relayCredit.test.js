import RelayCredit from 'c/relayCredit';
import quote from '@salesforce/apex/RelayController.calculate';
import { mount, cases, change, deferred, waitFor } from '@evan-hyer/lwc-jest';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

jest.mock('@salesforce/apex/RelayController.calculate', () => ({ default: jest.fn() }), {
    virtual: true,
});

const table = cases(
    readFileSync(join(__dirname, '../../../staticresources/RelayExamples.resource'), 'utf8'),
    'case,feeCents,minutes,planned,reason,creditCents',
    ['feeCents', 'minutes', 'creditCents'],
    ['planned'],
);
const labels = {
    belowMinimum: 'Under one hour',
    maintenance: 'Scheduled maintenance',
    standard: 'Standard (10%)',
    extended: 'Extended (25%)',
    capped: 'Maximum applied',
};

function setup() {
    const element = mount('c-relay-credit', RelayCredit);
    const root = element.shadowRoot;
    const inputs = [...root.querySelectorAll('lightning-input')];
    for (const input of inputs) input.reportValidity = jest.fn(() => true);
    return {
        element,
        inputs,
        click: () => root.querySelector('lightning-button').click(),
        message: () => root.querySelector('[aria-live]').textContent,
    };
}

it.each(table)('$case maps the request and handles the response', async (row) => {
    const { inputs, click, message } = setup();
    change(inputs[0], String(row.feeCents / 100));
    change(inputs[1], String(row.minutes));
    change(inputs[2], row.planned);
    // Simulate server rejection even if the real input would reject the value first.
    const invalid = row.reason === 'invalid';
    if (invalid) quote.mockRejectedValueOnce(new Error('private details'));
    else quote.mockResolvedValueOnce({ reason: row.reason, creditCents: row.creditCents });
    click();
    expect(quote).toHaveBeenCalledWith({
        feeCents: row.feeCents,
        minutes: row.minutes,
        planned: row.planned,
    });
    const expected = invalid
        ? 'Unable to calculate. Check inputs and Apex access.'
        : '$' + (row.creditCents / 100).toFixed(2) + ' · ' + labels[row.reason];
    await waitFor(() => expect(message()).toBe(expected));
});

it('ignores an outdated response after inputs change', async () => {
    const { inputs, click, message } = setup();
    const old = deferred();
    quote
        .mockReturnValueOnce(old.promise)
        .mockResolvedValueOnce({ reason: 'standard', creditCents: 500 });
    click();
    change(inputs[1], '60');
    click();
    await waitFor(() => expect(message()).toContain('$5.00'));
    old.resolve({ reason: 'extended', creditCents: 1250 });
    await old.promise;
    await Promise.resolve();
    expect(message()).toContain('$5.00');
});

it.each(['resolve', 'reject'])(
    'discards a late %s after editing without resubmitting',
    async (outcome) => {
        const { inputs, click, message } = setup();
        const pending = deferred();
        quote.mockReturnValueOnce(pending.promise);
        click();
        await waitFor(() => expect(message()).toContain('Calculating'));
        change(inputs[1], '60');
        await waitFor(() => expect(message()).toBe(''));
        if (outcome === 'resolve') pending.resolve({ reason: 'extended', creditCents: 1250 });
        else pending.reject(new Error('old request'));
        await Promise.allSettled([pending.promise]);
        await Promise.resolve();
        expect(message()).toBe('');
        expect(quote).toHaveBeenCalledTimes(1);
    },
);

it('blocks an invalid input before the request', () => {
    const { inputs, click } = setup();
    inputs[0].reportValidity.mockReturnValue(false);
    click();
    expect(quote).not.toHaveBeenCalled();
});
