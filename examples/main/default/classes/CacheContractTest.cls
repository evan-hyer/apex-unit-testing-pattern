@IsTest
private class CacheContractTest {
    // A per-instance cache with an injected clock. Misses never extend another key's lifetime.
    private class SourceException extends Exception {
    }
    private class Rates {
        Map<String, Integer> prices = new Map<String, Integer>{ 'East' => 0, 'West' => 9 };
        List<String> requests = new List<String>();
        Integer read(String zone) {
            requests.add(zone);
            if (!prices.containsKey(zone)) {
                throw new SourceException('Unavailable');
            }
            return prices.get(zone);
        }
    }
    private class CacheEntry {
        Integer price;
        Long expires;
        CacheEntry(Integer price, Long expires) {
            this.price = price;
            this.expires = expires;
        }
    }
    private class Prices {
        Rates source;
        Map<String, CacheEntry> entries = new Map<String, CacheEntry>();
        Prices(Rates source) {
            this.source = source;
        }
        Integer getPrice(String zone, Long nowMs) {
            CacheEntry found = entries.get(zone);
            if (found == null || found.expires <= nowMs) {
                found = new CacheEntry(source.read(zone), nowMs + 1000);
                entries.put(zone, found);
            }
            return found.price;
        }
        void invalidate(String zone) {
            entries.remove(zone);
        }
    }
    @IsTest
    static void honorsKeysExpiryAndInvalidation() {
        Rates source = new Rates();
        Prices prices = new Prices(source);
        SfCheck.that(prices.getPrice('East', 0)).isEqualTo(0);
        source.prices.put('East', 5);
        SfCheck.that(prices.getPrice('West', 1)).isEqualTo(9);
        SfCheck.that(prices.getPrice('East', 999)).isEqualTo(0);
        SfCheck.that(prices.getPrice('East', 1000)).isEqualTo(5);
        prices.invalidate('West');
        SfCheck.that(prices.getPrice('West', 1000)).isEqualTo(9);
        SfCheck.strings(source.requests)
            .containsExactly(new List<String>{ 'East', 'West', 'East', 'West' });
    }
    @IsTest
    static void failedLookupsDoNotPoisonRetries() {
        Rates source = new Rates();
        Prices prices = new Prices(source);
        try {
            prices.getPrice('North', 0);
            Assert.fail('Expected a miss');
        } catch (SourceException e) {
            Assert.areEqual('Unavailable', e.getMessage());
        }
        source.prices.put('North', 3);
        Assert.areEqual(3, prices.getPrice('North', 1));
        source.prices.put('North', 8);
        Prices separate = new Prices(source);
        Assert.areEqual(8, separate.getPrice('North', 2));
        Assert.areEqual(3, prices.getPrice('North', 2));
        SfCheck.strings(source.requests)
            .containsExactly(new List<String>{ 'North', 'North', 'North' });
    }
}
