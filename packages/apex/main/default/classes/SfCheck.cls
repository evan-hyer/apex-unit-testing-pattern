@IsTest
public class SfCheck {
    public class CheckException extends Exception {}
    public interface Action { void run(); }
    public interface Checks { void verify(Report results); }

    public static Subject that(Object actual) { return new Subject(actual); }
    public static NumberCheck decimalValue(Decimal actual) { return new NumberCheck(actual); }
    public static Strings strings(List<String> actual) { return new Strings(actual); }

    private static String show(Object value) {
        if (value == null) return 'null';
        if (value instanceof SObject) return '[record]';
        String rendered = String.valueOf(value);
        return rendered.length() > 120 ? rendered.left(117) + '...' : rendered;
    }

    public class Subject {
        private Object actual;
        private String label = 'value';
        private Boolean masked = false;
        public Subject(Object value) { actual = value; }
        public Subject because(String reason) { label = reason; return this; }
        public Subject mask() { masked = true; return this; }
        public Subject isEqualTo(Object expected) {
            if (masked) {
                if (!same(expected, actual)) throw new CheckException(label + ' differed (masked)');
            } else {
                Assert.areEqual(expected, actual, label);
            }
            return this;
        }
        public Subject isNotNull() { Assert.isNotNull(actual, label); return this; }
        public Subject isNull() { Assert.isTrue(actual == null, label + ' should be null'); return this; }
        public Subject hasField(Schema.SObjectField field, Object expected) {
            Assert.isTrue(actual instanceof SObject, label + ' requires an sObject');
            Object value = ((SObject) actual).get(field);
            Subject child = new Subject(value).because(label + '.' + field.getDescribe().getName());
            if (masked) child.mask();
            child.isEqualTo(expected);
            return this;
        }
    }

    private static Boolean same(Object expected, Object actual) {
        return expected == null ? actual == null : expected.equals(actual);
    }

    public class NumberCheck {
        private Decimal actual;
        private String label = 'amount';
        public NumberCheck(Decimal value) { actual = value; }
        public NumberCheck because(String reason) { label = reason; return this; }
        public NumberCheck isEqualTo(Decimal expected) {
            Assert.areEqual(expected, actual, label);
            return this;
        }
        public NumberCheck isWithin(Decimal tolerance, Decimal expected) {
            Assert.isTrue(tolerance != null && tolerance >= 0, 'Tolerance must be nonnegative');
            Assert.isNotNull(actual, label);
            Assert.isNotNull(expected, 'Expected amount');
            Assert.isTrue((actual - expected).abs() <= tolerance,
                label + ' expected ' + expected + ' +/- ' + tolerance + ', received ' + actual);
            return this;
        }
    }

    public class Strings {
        private List<String> actual;
        public Strings(List<String> values) { actual = values; }
        public Strings containsExactly(List<String> expected) {
            Assert.isNotNull(actual);
            Assert.isNotNull(expected);
            for (Integer i = 0; i < Math.max(actual.size(), expected.size()); i++) {
                if (i >= actual.size()) throw new CheckException('Missing index ' + i + ' expected ' + show(expected[i]));
                if (i >= expected.size()) throw new CheckException('Extra index ' + i + ' received ' + show(actual[i]));
                Assert.areEqual(expected[i], actual[i], 'Difference at index ' + i);
            }
            return this;
        }
        public Strings equivalentTo(List<String> expected) {
            Assert.isNotNull(actual);
            Assert.isNotNull(expected);
            if (counts(expected) != counts(actual)) throw new CheckException('Unordered frequencies expected ' + show(counts(expected)) + ', received ' + show(counts(actual)));
            return this;
        }
        private Map<String, Integer> counts(List<String> values) {
            Map<String, Integer> result = new Map<String, Integer>();
            for (String item : values) {
                result.put(item, result.containsKey(item) ? result.get(item) + 1 : 1);
            }
            return result;
        }
    }

    public static Exception throwsType(Type expected, Action action) {
        Exception caught;
        try { action.run(); } catch (Exception failure) { caught = failure; }
        Assert.isNotNull(caught, 'Expected ' + expected.getName() + ' but action returned');
        Assert.areEqual(expected.getName(), caught.getTypeName(), 'Exception type');
        return caught;
    }

    public static void together(Checks checks) {
        Report results = new Report();
        checks.verify(results);
        results.finish();
    }
    public class Report {
        private List<String> errors = new List<String>();
        private Integer mismatches = 0;
        private Integer checksMade = 0;
        public Integer size() { return checksMade; }
        public void compare(String path, Object expected, Object actual) {
            checksMade++;
            if (same(expected, actual)) return;
            mismatches++;
            if (errors.size() < 10) errors.add(show(path) + ' expected ' + show(expected) + ', received ' + show(actual));
        }
        public void finish() {
            Assert.isTrue(checksMade > 0, 'No assertions executed');
            if (mismatches > 0) throw new CheckException(String.join(errors, '\n') +
                (mismatches > errors.size() ? '\nOmitted ' + (mismatches - errors.size()) : ''));
        }
    }

    public class Budget {
        private Integer queries = Limits.getQueries();
        private Integer writes = Limits.getDmlStatements();
        private Integer calls = Limits.getCallouts();
        public Budget atMost(Integer maxQueries, Integer maxWrites, Integer maxCalls) {
            checkDelta('SOQL', Limits.getQueries() - queries, maxQueries);
            checkDelta('DML', Limits.getDmlStatements() - writes, maxWrites);
            checkDelta('Callouts', Limits.getCallouts() - calls, maxCalls);
            return this;
        }
        private void checkDelta(String label, Integer used, Integer allowed) {
            Assert.isTrue(used >= 0 && used <= allowed, label + ' used ' + used + ', allowed ' + allowed);
        }
    }
}
