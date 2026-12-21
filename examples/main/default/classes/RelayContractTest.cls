@IsTest
public class RelayContractTest implements SfCases.Scenario {
    private static List<SfCases.Row> loadCases() {
        StaticResource source = [
            SELECT Body
            FROM StaticResource
            WHERE Name = 'RelayExamples' AND NamespacePrefix = null
            LIMIT 1
        ];
        return SfCases.parse(
            source.Body.toString(),
            'case,feeCents,minutes,planned,reason,creditCents',
            new Set<String>{ 'feeCents', 'minutes', 'creditCents' },
            new Set<String>{ 'planned' }
        );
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
            if (!'invalid'.equals(row.text('reason'))) {
                throw rejected;
            }
            report.compare(
                row.label + '.validation',
                'Check the monthly fee and outage duration.',
                rejected.getMessage()
            );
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
