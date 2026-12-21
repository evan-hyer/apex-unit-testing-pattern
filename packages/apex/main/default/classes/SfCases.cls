/** Parses small unquoted test tables and runs their named rows in one Apex transaction. */
@IsTest
public class SfCases {
    public class InvalidTableException extends Exception {
    }

    public interface Scenario {
        void verify(Row row, SfCheck.Report results);
    }

    /** One immutable copy of the case inputs and expected results. */
    public class Row {
        public String label { get; private set; }
        private final Map<String, String> fields;
        public Row(Map<String, String> values) {
            fields = values.clone();
            label = fields.get('case');
            if (String.isBlank(label)) {
                throw new InvalidTableException('Every row needs a case ID');
            }
        }
        public String text(String column) {
            if (!fields.containsKey(column)) {
                throw new InvalidTableException(label + ' missing ' + column);
            }
            return fields.get(column);
        }
        public Integer numberValue(String column) {
            return parseNumber(text(column), label + '.' + column);
        }
        public Boolean flag(String column) {
            String value = text(column);
            if (!'true'.equals(value) && !'false'.equals(value)) {
                throw new InvalidTableException('Invalid Boolean ' + label + '.' + column);
            }
            return Boolean.valueOf(value);
        }
    }

    private static Integer parseNumber(String value, String path) {
        Integer parsed;
        try {
            parsed = Integer.valueOf(value);
        } catch (TypeException invalid) {
            throw new InvalidTableException('Invalid integer ' + path);
        }
        if (parsed == null || !String.valueOf(parsed).equals(value)) {
            throw new InvalidTableException('Invalid integer ' + path);
        }
        return parsed;
    }

    private static List<String> columnsFor(String header) {
        List<String> columns = header.split(',');
        Set<String> names = new Set<String>(columns);
        if (
            columns.isEmpty() ||
            !'case'.equals(columns[0]) ||
            names.size() != columns.size() ||
            header.endsWith(',')
        ) {
            throw new InvalidTableException('Expected case then unique column names');
        }
        for (String name : names) {
            if (String.isBlank(name) || !name.equals(name.trim())) {
                throw new InvalidTableException('Blank or padded column');
            }
        }
        return columns;
    }

    private static void validateTypes(
        List<String> columns,
        Set<String> numbers,
        Set<String> flags
    ) {
        Set<String> types = numbers.clone();
        types.addAll(flags);
        if (
            types.contains('case') ||
            !new Set<String>(columns).containsAll(types) ||
            types.size() != numbers.size() + flags.size()
        ) {
            throw new InvalidTableException(
                'Expected distinct numeric and Boolean columns outside case'
            );
        }
    }

    private static Row readRow(String line, List<String> columns, Integer position) {
        List<String> cells = line.split(',');
        if (cells.size() != columns.size() || line.endsWith(',')) {
            throw new InvalidTableException('Wrong column count at line ' + position);
        }
        Map<String, String> values = new Map<String, String>();
        for (Integer j = 0; j < columns.size(); j++) {
            String value = cells[j];
            if (String.isBlank(value) || !value.equals(value.trim())) {
                throw new InvalidTableException('Invalid ' + columns[j] + ' at line ' + position);
            }
            values.put(columns[j], value);
        }
        return new Row(values);
    }

    private static List<String> readLines(String csv, String header) {
        if (String.isBlank(csv) || csv.contains('"') || String.isBlank(header)) {
            throw new InvalidTableException('Expected unquoted rows with a header');
        }
        List<String> lines = csv.replace('\r\n', '\n').split('\n');
        if (lines.size() < 2 || !header.equals(lines[0])) {
            throw new InvalidTableException('Invalid header or no data');
        }
        return lines;
    }

    /** Validate the complete schema and all values before invoking any application code. */
    public static List<Row> parse(
        String csv,
        String header,
        Set<String> numbers,
        Set<String> flags
    ) {
        List<String> lines = readLines(csv, header);
        List<String> columns = columnsFor(header);
        validateTypes(columns, numbers, flags);
        Set<String> seen = new Set<String>();
        List<Row> rows = new List<Row>();
        for (Integer i = 1; i < lines.size(); i++) {
            Row item = readRow(lines[i], columns, i + 1);
            if (!seen.add(item.label)) {
                throw new InvalidTableException('Duplicate case at line ' + (i + 1));
            }
            for (String name : numbers) {
                item.numberValue(name);
            }
            for (String name : flags) {
                item.flag(name);
            }
            rows.add(item);
        }
        return rows;
    }

    /** Select exactly one case by its case-sensitive ID. The caller owns the transaction. */
    public static void runOne(List<Row> rows, String caseId, Scenario scenario) {
        if (String.isBlank(caseId) || rows == null) {
            throw new InvalidTableException('Expected rows and a case ID');
        }
        Row selected;
        for (Row item : rows) {
            if (caseId.equals(item.label)) {
                if (selected != null) {
                    throw new InvalidTableException('Duplicate case ID ' + caseId);
                }
                selected = item;
            }
        }
        if (selected == null) {
            throw new InvalidTableException('Unknown case ID ' + caseId);
        }
        run(new List<Row>{ selected }, scenario);
    }

    /** Every scenario must contribute at least one comparison to the shared report. */
    public static void run(List<Row> rows, Scenario scenario) {
        SfCheck.Report results = new SfCheck.Report();
        for (Row item : rows) {
            Integer before = results.size();
            scenario.verify(item, results);
            Assert.isTrue(results.size() > before, 'No checks for ' + item.label);
        }
        results.finish();
    }
}
