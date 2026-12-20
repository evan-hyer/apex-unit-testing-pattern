@IsTest
private class RenewalFixtureTest {
    @TestSetup
    static void stage() {
        Account buyer = new Account(Name = 'SfCheck Renewal Buyer');
        insert buyer;
        insert new List<Contact>{
            new Contact(AccountId = buyer.Id, LastName = 'Buyer'),
            new Contact(AccountId = buyer.Id, LastName = 'Reviewer')
        };
    }
    private static Account loadBuyer() {
        return [
            SELECT Id, (SELECT Id, LastName FROM Contacts ORDER BY LastName)
            FROM Account
            WHERE Name = 'SfCheck Renewal Buyer'
        ];
    }
    @IsTest
    static void oneMethodCanRemoveAContact() {
        Account buyer = loadBuyer();
        Contact removed = buyer.Contacts[0];
        delete removed;
        SfCheck.that(loadBuyer().Contacts.size()).isEqualTo(1);
    }
    @IsTest
    static void eachMethodStartsWithBoth() {
        SfCheck.Budget cost = new SfCheck.Budget();
        Account buyer = loadBuyer();
        cost.atMost(1, 0, 0).atMostChildQueries(1);
        SfCheck.that(buyer.Contacts.size()).isEqualTo(2);
        SfCheck.that(buyer.Contacts[1]).hasField(Contact.LastName, 'Reviewer');
    }
}
