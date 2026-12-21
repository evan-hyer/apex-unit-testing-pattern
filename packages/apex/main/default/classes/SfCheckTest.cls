@IsTest
private class SfCheckTest {
    private class Capture implements SfCases.Scenario {
        List<String> seen = new List<String>();
        public void verify(SfCases.Row row, SfCheck.Report report) {
            seen.add(row.label);
            report.compare(row.label + '.n', 2, row.numberValue('n'));
        }
    }

    @IsTest
    static void selectsOneExactCaseWithoutChangingTheTable() {
        List<SfCases.Row> rows = SfCases.parse(
            'case,n\nA,1\na,2', 'case,n', new Set<String>{ 'n' }, new Set<String>()
        );
        Capture scenario = new Capture();
        SfCases.runOne(rows, 'a', scenario);
        Assert.areEqual(new List<String>{ 'a' }, scenario.seen);
        Assert.areEqual(2, rows.size());
        try {
            SfCases.runOne(rows, 'A', scenario);
            Assert.fail('Expected the selected comparison to fail');
        } catch (SfCheck.CheckException failure) {
            Assert.isTrue(failure.getMessage().contains('A.n'));
        }
    }

    @IsTest
    static void rejectsMissingAndAmbiguousCasesBeforeVerification() {
        SfCases.Row row = new SfCases.Row(new Map<String, String>{ 'case' => '001' });
        Capture scenario = new Capture();
        for (String idValue : new List<String>{ null, ' ', '1', '001' }) {
            try {
                SfCases.runOne(new List<SfCases.Row>{ row, row }, idValue, scenario);
                Assert.fail('Expected a missing or ambiguous case');
            } catch (SfCases.InvalidTableException expected) {
                Assert.isTrue(expected.getMessage().contains('case ID'));
            }
        }
        Assert.areEqual(0, scenario.seen.size());
    }
    @IsTest
    static void boundsDiagnosticsAcrossABatch() {
        SfCheck.Budget cost = new SfCheck.Budget();
        SfCheck.Report report = new SfCheck.Report();
        for (Integer i = 0; i < 200; i++) {
            report.compare('row-' + i, i, i + 1);
        }
        Assert.areEqual(200, report.size());
        String original;
        try {
            report.finish();
            Assert.fail('Mismatches must fail the batch');
        } catch (SfCheck.CheckException e) {
            original = e.getMessage();
            Assert.isTrue(e.getMessage().contains('Omitted 190'));
            Assert.isFalse(e.getMessage().contains('row-10 '));
        }
        try {
            report.finish();
            Assert.fail('Repeated checks must still fail');
        } catch (SfCheck.CheckException e) {
            Assert.areEqual(original, e.getMessage(), 'Reporting must not mutate the failure list');
        }
        cost.atMost(0, 0, 0).atMostChildQueries(0);
    }
    private class Reject implements SfCheck.Action {
        public void run() {
            throw new IllegalArgumentException('bad quantity');
        }
    }
    private class Accept implements SfCheck.Action {
        Boolean invoked = false;
        public void run() {
            invoked = true;
        }
    }
    @IsTest
    static void distinguishesMissingWrongAndAbsentActions() {
        try {
            SfCheck.throwsType(NullPointerException.class, null);
            Assert.fail('A missing action must be rejected before invocation');
        } catch (IllegalArgumentException e) {
            Assert.isTrue(e.getMessage().contains('action'));
        }
        try {
            SfCheck.throwsType(NullPointerException.class, new Reject());
            Assert.fail('Expected the original exception');
        } catch (IllegalArgumentException e) {
            Assert.areEqual('bad quantity', e.getMessage());
        }
        Accept successful = new Accept();
        try {
            SfCheck.throwsType(IllegalArgumentException.class, successful);
            Assert.fail('An action that returns must fail');
        } catch (SfCheck.CheckException e) {
            Assert.isTrue(successful.invoked);
            Assert.isTrue(e.getMessage().contains('returned'));
        }
    }
    private class Compare implements SfCheck.Checks {
        public void verify(SfCheck.Report report) {
            report.compare('four-hours.reason', 'extended', 'standard');
            report.compare('four-hours.creditCents', 1250, 500);
        }
    }
    @IsTest
    static void fluentChecksArePure() {
        SfCheck.Budget cost = new SfCheck.Budget();
        SfCheck.that(true).because('enabled').isNotNull().isEqualTo(true);
        SfCheck.that(null).isNull();
        SfCheck.that(new Account(Name = 'Example')).hasField(Account.Name, 'Example');
        SfCheck.decimalValue(12.35).because('rounding').isEqualTo(12.35).isWithin(0.01, 12.34);
        SfCheck.strings(new List<String>{ 'a', 'a', 'b' })
            .equivalentTo(new List<String>{ 'a', 'b', 'a' })
            .containsExactly(new List<String>{ 'a', 'a', 'b' });
        Assert.areEqual(
            'bad quantity',
            SfCheck.throwsType(IllegalArgumentException.class, new Reject()).getMessage()
        );
        cost.atMost(0, 0, 0);
    }
    @IsTest
    static void reportsBothFields() {
        String failure;
        try {
            SfCheck.together(new Compare());
        } catch (SfCheck.CheckException e) {
            failure = e.getMessage();
        }
        Assert.isNotNull(failure);
        Assert.isTrue(
            failure.contains('four-hours.reason') && failure.contains('four-hours.creditCents')
        );
    }
    @IsTest
    static void detectsExtraEventsAndDuplicateCounts() {
        String failure;
        try {
            SfCheck.strings(new List<String>{ 'flush', 'flush' })
                .containsExactly(new List<String>{ 'flush' });
        } catch (SfCheck.CheckException e) {
            failure = e.getMessage();
        }
        Assert.isTrue(failure.contains('Extra index 1'));
        Boolean rejected = false;
        try {
            SfCheck.strings(new List<String>{ 'a', 'a', 'b' })
                .equivalentTo(new List<String>{ 'a', 'b', 'b' });
        } catch (SfCheck.CheckException e) {
            rejected = true;
        }
        Assert.isTrue(rejected);
    }
    @IsTest
    static void masksSensitiveValues() {
        String failure;
        try {
            SfCheck.that('hidden').mask().isEqualTo('secret');
        } catch (SfCheck.CheckException e) {
            failure = e.getMessage();
        }
        Assert.isTrue(
            failure.contains('masked') && !failure.contains('hidden') && !failure.contains('secret')
        );
    }
    @IsTest
    static void rejectsBadCasesBeforeExecution() {
        SfCases.Row row = SfCases.parse(
            'case,n\n001,1',
            'case,n',
            new Set<String>{ 'n' },
            new Set<String>()
        )[0];
        Assert.areEqual('001', row.label);
        Boolean invalidId = false;
        try {
            SfCases.parse('case,n\n1,1', 'case,n', new Set<String>{ 'case' }, new Set<String>());
        } catch (SfCases.InvalidTableException e) {
            invalidId = true;
        }
        Assert.isTrue(invalidId);
        for (
            String invalid : new List<String>{
                '',
                'bad',
                'a,1,true\na,2,false',
                'a,1,TRUE',
                'a,01,true',
                'a,1,true,',
                '"a",1,false',
                'a,2147483648,false'
            }
        ) {
            Boolean rejected = false;
            try {
                SfCases.parse(
                    'case,n,b\n' + invalid,
                    'case,n,b',
                    new Set<String>{ 'n' },
                    new Set<String>{ 'b' }
                );
            } catch (SfCases.InvalidTableException e) {
                rejected = true;
            }
            Assert.isTrue(rejected, invalid);
        }
    }
}
