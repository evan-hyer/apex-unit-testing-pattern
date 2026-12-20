@IsTest
public class SfCases {
    public class InvalidTableException extends Exception {}
    public interface Scenario { void verify(Row row, SfCheck.Report results); }
    public class Row {
        public String label { get; private set; }
        private Map<String, String> fields;
        public Row(Map<String, String> values) {
            fields = values.clone();
            label = fields.get('case');
        }
        public String text(String column) {
            if (!fields.containsKey(column)) throw new InvalidTableException(label + ' missing ' + column);
            return fields.get(column);
        }
        public Integer numberValue(String column) { return Integer.valueOf(text(column)); }
        public Boolean flag(String column) { return Boolean.valueOf(text(column)); }
    }

    // The first column is the case ID. Values deliberately exclude CSV quoting.
    public static List<Row> parse(String csv, String header, Set<String> numbers, Set<String> flags) {
        if (String.isBlank(csv) || csv.contains('"')) throw new InvalidTableException('Expected unquoted rows');
        List<String> lines = csv.replace('\r\n', '\n').split('\n');
        if (lines.size() < 2 || !header.equals(lines[0])) throw new InvalidTableException('Invalid header or no data');
        List<String> columns = header.split(',');
        Set<String> names = new Set<String>(columns);
        Set<String> overlap = numbers.clone();
        overlap.retainAll(flags);
        if (!overlap.isEmpty() || numbers.contains('case') || flags.contains('case') ||
            !columns[0].equals('case') || names.size() != columns.size() || header.endsWith(',') ||
            !names.containsAll(numbers) || !names.containsAll(flags)) throw new InvalidTableException('Invalid schema');
        Set<String> seen = new Set<String>();
        List<Row> rows = new List<Row>();
        for (Integer i = 1; i < lines.size(); i++) {
            List<String> cells = lines[i].split(',');
            if (cells.size() != columns.size() || lines[i].endsWith(',') || !seen.add(cells[0]))
                throw new InvalidTableException('Invalid width or duplicate ID at line ' + (i + 1));
            Map<String, String> values = new Map<String, String>();
            for (Integer j = 0; j < columns.size(); j++) {
                String key = columns[j], value = cells[j];
                if (String.isBlank(key) || !key.equals(key.trim()) || String.isBlank(value) || !value.equals(value.trim()) ||
                    (flags.contains(key) && !new Set<String>{'true','false'}.contains(value)))
                    throw new InvalidTableException('Invalid ' + key + ' at line ' + (i + 1));
                if (numbers.contains(key)) {
                    try {
                        if (!String.valueOf(Integer.valueOf(value)).equals(value)) throw new InvalidTableException();
                    } catch (Exception invalid) {
                        throw new InvalidTableException('Invalid integer ' + key + ' at line ' + (i + 1));
                    }
                }
                values.put(key, value);
            }
            rows.add(new Row(values));
        }
        return rows;
    }

    public static void run(List<Row> rows, Scenario scenario) {
        SfCheck.Report results = new SfCheck.Report();
        for (Row row : rows) {
            Integer before = results.size();
            scenario.verify(row, results);
            Assert.isTrue(results.size() > before, 'No checks for ' + row.label);
        }
        results.finish();
    }
}
