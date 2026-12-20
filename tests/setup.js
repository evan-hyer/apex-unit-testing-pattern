const { registerSa11yMatcher } = require('@sa11y/jest');
const { matchers, cleanup } = require('@evan-hyer/lwc-jest');
registerSa11yMatcher();
expect.extend(matchers);
afterEach(() => {
    cleanup();
    jest.resetAllMocks();
    jest.useRealTimers();
});
