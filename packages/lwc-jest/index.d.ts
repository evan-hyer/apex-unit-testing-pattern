export function mount<T extends HTMLElement = HTMLElement>(tag: string, component: Function, props?: object, parent?: HTMLElement): T;
export function capture(target: EventTarget, name: string): {name: string; events: Event[]; stop(): void};
export function cleanup(): void;
export function change(input: Element, value: string | number | boolean): void;
export function deferred<T = unknown>(): {promise: Promise<T>; resolve(value: T): void; reject(reason?: unknown): void};
export function waitFor(check: () => void | boolean, turns?: number): Promise<void>;
export function jsonFixture<T>(template: T): () => T;
export function cases(csv: string, header: string, numbers?: string[], flags?: string[]): Array<{case: string} & Record<string, string | number | boolean>>;
export const matchers: Record<'toHaveEmittedTimes' | 'toHaveWireConfig', (actual: any, expected: any) => {pass: boolean; message(): string}>;
declare global {
    namespace jest {
        interface Matchers<R> {
            toHaveEmittedTimes(count: number): R;
            toHaveWireConfig(expected: object): R;
        }
    }
}
