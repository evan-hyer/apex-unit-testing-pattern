---
name: test-salesforce-lwc
description: Build and debug Salesforce LWC Jest tests with the project's installed helpers, mocked Apex, wire adapters, accessible DOM checks, events, race conditions and isolated data fixtures.
---

# Test observable Lightning behavior

Read the component, nearest test, package lock, Jest config and project instructions. Inspect the installed testing library's exports, types and consumer examples. Prefer its verified helpers for mount, event capture, controlled promises and cleanup. When absent, compose the same behaviors with the existing sfdx-lwc-jest runner and native Jest. Explain any fallback. Never import a name found only in a proposal.

## Build a fresh scenario

With `@evan-hyer/lwc-jest` 0.1.0 use `expect.extend(matchers)` and `afterEach(cleanup)` once per environment. Create the element with `mount(tag, Component, props)`. Register `capture(el, 'quotepreviewed')` before the action, then use `toHaveEmittedTimes` on the capture and inspect its events array. Use `toHaveWireConfig` on the Salesforce adapter. The package's `waitFor` takes a synchronous assertion and a microtask count, not a timeout in milliseconds. Use `cases(csv, header, integerColumns, booleanColumns)` for named unquoted rows.

- Keep jest.mock declarations and Salesforce virtual module names visible in the test. Reuse configured Lightning mocks, Salesforce adapters and accessibility setup. Preserve existing module mappings and setup hooks.
- Import plain fixture data once. Give each test a deep copy of nested mutable data or construct a fresh object from a factory. Reset mock implementations and queued responses that can leak into another row. Mount a new component for each case, set public arguments before append and remove owned roots, listeners and timers after each test.
- Use named it.each cases with explicit units. For a shared Apex table, adapt inputs and outputs at the boundary. A mocked response tests rendering and interaction. Verify the business rule independently in Apex.

## Test transitions

For imperative Apex, capture events before the action. Hold the first request pending, click twice and verify one exact payload. Resolve it, then assert the rendered result and one event with the expected detail. Reject on a fresh attempt, verify a safe error and retry. When the component supports reset, resolve an older request last and check that it cannot replace the newer result.

For wire data, use the runner's adapter matching the source. Check configuration and emit success, empty, error and recovery. Verify public properties and rendered behavior. Avoid depending on internal markup of Lightning base component stubs.

Wait for the specific observable update. Advance fake timers deliberately and restore real timers. Retry only observations with a deadline. A resolved promise does not drain arbitrary async work. Avoid sleeps and retries that repeat the action.

For cache tests, return different values for different keys, including a valid zero. Check each result, the sequence of loader arguments and isolation across instances. Use a fake clock for expiry when supported.

Run the project's focused Jest command and neighboring suite. Check that cleanup works when cases run together. Report runner version, covered transitions, and any behavior requiring an actual Salesforce org.
