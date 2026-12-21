@IsTest
public class RelayContractTest implements SfCases.Scenario {
    private static List<SfCases.Row> loadCases() {
        StaticResource source = [
            SELECT Body
            FROM StaticResource
            WHERE Name = 'RelayExamples'
            LIMIT 1
        ];
        List<SfCases.Row> rows = SfCases.parse(
            source.Body.toString(),
            'case,feeCents,minutes,planned,reason,creditCents',
            new Set<String>{ 'feeCents', 'minutes', 'creditCents' },
            new Set<String>{ 'planned' }
        );
        Assert.areEqual(14, rows.size());
        return rows;
    }
    public static void runCase(String caseId) {
        List<SfCases.Row> rows = loadCases();
        SfCheck.Budget cost = new SfCheck.Budget();
        SfCases.runOne(rows, caseId, new RelayContractTest());
        cost.atMost(0, 0, 0);
    }
    @IsTest
    static void allCredits() {
        List<SfCases.Row> rows = loadCases();
        SfCheck.Budget cost = new SfCheck.Budget();
        SfCases.run(rows, new RelayContractTest());
        cost.atMost(0, 0, 0);
    }
    public void verify(SfCases.Row row, SfCheck.Report report) {
        RelayQuote result;
        try {
            result = RelayController.calculate(
                row.numberValue('feeCents'),
                row.numberValue('minutes'),
                row.flag('planned')
            );
        } catch (AuraHandledException rejected) {
            report.compare(row.label + '.reason', row.text('reason'), 'invalid');
            report.compare(row.label + '.creditCents', row.numberValue('creditCents'), 0);
            return;
        }
        report.compare(row.label + '.exception', row.text('reason') == 'invalid', false);
        report.compare(row.label + '.reason', row.text('reason'), result.reason);
        report.compare(
            row.label + '.creditCents',
            row.numberValue('creditCents'),
            result.creditCents
        );
    }
}
