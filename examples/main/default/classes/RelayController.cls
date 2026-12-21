public with sharing class RelayController {
    @AuraEnabled(cacheable=true)
    public static RelayQuote calculate(Integer feeCents, Integer minutes, Boolean planned) {
        if (!inRange(feeCents, 1, 100000) || !inRange(minutes, 0, 44640) || planned == null) {
            String message = 'Check the monthly fee and outage duration.';
            AuraHandledException rejection = new AuraHandledException(message);
            // Expose the same safe validation message to Apex and the Lightning client.
            rejection.setMessage(message);
            throw rejection;
        }
        if (planned) {
            return new RelayQuote('maintenance', 0);
        }
        if (minutes < 60) {
            return new RelayQuote('belowMinimum', 0);
        }

        return pricedQuote(feeCents, minutes >= 240 ? 0.25 : 0.10);
    }

    private static RelayQuote pricedQuote(Integer feeCents, Decimal rate) {
        Integer cents = (feeCents * rate).setScale(0, RoundingMode.HALF_UP).intValue();
        if (cents > 2000) {
            return new RelayQuote('capped', 2000);
        }
        return new RelayQuote(rate == 0.25 ? 'extended' : 'standard', cents);
    }

    private static Boolean inRange(Integer value, Integer minimum, Integer maximum) {
        return value != null && value >= minimum && value <= maximum;
    }
}
