import CreditWire from 'c/creditWire';
import { getRecord } from 'lightning/uiRecordApi';
import calculate from '@salesforce/apex/RelayController.calculate';
import { mount, waitFor, capture, cleanup } from '@evan-hyer/lwc-jest';

jest.mock(
    '@salesforce/apex/RelayController.calculate',
    () => ({
        default: require('@salesforce/sfdx-lwc-jest').createApexTestWireAdapter(jest.fn()),
    }),
    { virtual: true },
);

it('checks configuration, errors, recovery and accessibility', async () => {
    const el = mount('c-credit-wire', CreditWire, { recordId: '001000000000001', minutes: 240 });
    const live = () => el.shadowRoot.querySelector('[aria-live]').textContent;
    await waitFor(() =>
        expect(calculate).toHaveWireConfig({ minutes: 240, planned: false, feeCents: 5000 }),
    );
    expect(calculate).not.toHaveWireConfig({ minutes: 1 });
    expect(getRecord.getLastConfig().recordId).toBe('001000000000001');
    expect(live()).toBe('Waiting');
    getRecord.emit({ fields: { Name: { value: 'Summit' } } });
    calculate.error();
    await waitFor(() => expect(live()).toBe('Unavailable'));
    expect(el.shadowRoot.querySelector('p').textContent).toBe('Summit');
    calculate.emit({ creditCents: 1250 });
    await waitFor(() => expect(live()).toBe('1250 cents'));
    await expect(el).toBeAccessible();
});

it('distinguishes undefined wire properties from missing ones', () => {
    const adapter = { getLastConfig: () => ({ recordId: undefined }) };
    expect(adapter).not.toHaveWireConfig({});
    expect(adapter).toHaveWireConfig({ recordId: undefined });
});

it('cleans up listeners and owned components only', () => {
    const other = document.createElement('div');
    document.body.appendChild(other);
    try {
        const el = mount('c-credit-wire', CreditWire);
        const events = capture(el, 'done');
        el.dispatchEvent(new CustomEvent('done', { detail: 123 }));
        expect(events.events[0].detail).toBe(123);
        expect(events).not.toHaveEmittedTimes(0);
        cleanup();
        el.dispatchEvent(new CustomEvent('done'));
        expect(events).toHaveEmittedTimes(1);
        expect(el.isConnected).toBe(false);
        expect(other.isConnected).toBe(true);
    } finally {
        other.remove();
    }
});
