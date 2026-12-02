import Foundation
import Testing
@testable import ContactRankingKit

struct ContactRankerTests {

    private let me = UserProfile(
        lastName: "Witherspoon",
        phoneNumbers: ["+1 (312) 555-0199"],
        emailAddresses: ["Me@Example.com"]
    )

    private var ranker: ContactRanker { ContactRanker(me: me, wordLists: .testing()) }

    // MARK: - Exclusions

    @Test
    func `no phone and no email is excluded`() {
        let contact = makeContact(first: "Jamie", last: "Lee")
        #expect(ranker.exclusionReason(for: contact) == .noWayToReach)
    }

    @Test
    func `blank emails do not count as a way to reach`() {
        let contact = makeContact(first: "Jamie", last: "Lee", emails: ["  "])
        #expect(ranker.exclusionReason(for: contact) == .noWayToReach)
    }

    @Test
    func `a number with no digits is not a way to reach`() {
        let contact = makeContact(first: "Jamie", last: "Lee", phones: ["()"])
        #expect(ranker.exclusionReason(for: contact) == .noWayToReach)
    }

    @Test
    func `an organization card is excluded`() {
        let contact = makeContact(
            first: "Joe's", last: "Plumbing", phones: ["3125550142"], isOrganization: true
        )
        #expect(ranker.exclusionReason(for: contact) == .businessCard)
    }

    @Test
    func `a card with no given or family name is excluded`() {
        let contact = makeContact(first: "", last: "", phones: ["3125550142"], nickname: "Buddy")
        #expect(ranker.exclusionReason(for: contact) == .businessCard)
    }

    @Test(arguments: [
        ["+1 312 555 0199"],
        ["(312) 555-0199"],
        ["3125550199"],
    ])
    func `a matching phone number in any format is the own card`(phones: [String]) {
        let contact = makeContact(first: "Ricky", last: "W", phones: phones)
        #expect(ranker.exclusionReason(for: contact) == .ownCard)
    }

    @Test
    func `a matching email ignoring case is the own card`() {
        let contact = makeContact(first: "Ricky", last: "W", emails: [" me@example.COM "])
        #expect(ranker.exclusionReason(for: contact) == .ownCard)
    }

    @Test
    func `a short number is not matched against an empty own phone`() {
        let noPhoneRanker = ContactRanker(me: UserProfile(lastName: "Lee"), wordLists: .testing())
        let contact = makeContact(first: "Sam", last: "Lee", phones: ["5550100"])
        #expect(noPhoneRanker.exclusionReason(for: contact) == nil)
    }

    @Test(arguments: ["555-0100", "(555) 010-0000", "12345", "+1 555 0100"])
    func `a name that is only digits and punctuation is excluded`(name: String) {
        let contact = makeContact(first: name, last: "", phones: ["3125550142"])
        #expect(ranker.exclusionReason(for: contact) == .nameIsOnlyNumber)
    }

    @Test
    func `a name with letters and digits is kept`() {
        let contact = makeContact(first: "Agent", last: "007", phones: ["3125550142"])
        #expect(ranker.exclusionReason(for: contact) == nil)
    }

    @Test
    func `only a toll-free number and no email is excluded`() {
        let contact = makeContact(first: "Sarah", last: "Johnson", phones: ["+1-800-555-0100"])
        #expect(ranker.exclusionReason(for: contact) == .onlyUnusableNumbers)
    }

    @Test(arguments: ["8335550100", "8445550100", "8555550100", "8665550100", "8775550100", "8885550100"])
    func `every toll-free area code is unusable`(number: String) {
        let contact = makeContact(first: "Sarah", last: "Johnson", phones: [number])
        #expect(ranker.exclusionReason(for: contact) == .onlyUnusableNumbers)
    }

    @Test
    func `a toll-free number plus a mobile number is kept`() {
        let contact = makeContact(
            first: "Sarah",
            last: "Johnson",
            phones: ["8005550100", "3125550142"],
            phoneLabels: ["_$!<Work>!$_", "_$!<Mobile>!$_"]
        )
        #expect(ranker.exclusionReason(for: contact) == nil)
    }

    @Test
    func `a toll-free number plus an email is kept`() {
        let contact = makeContact(first: "Sarah", last: "Johnson", phones: ["8005550100"], emails: ["s@example.com"])
        #expect(ranker.exclusionReason(for: contact) == nil)
    }

    @Test
    func `a six digit number is unusable and a seven digit number is usable`() {
        let short = makeContact(first: "Sarah", last: "Johnson", phones: ["555010"])
        let long = makeContact(first: "Sarah", last: "Johnson", phones: ["5550100"])
        #expect(ranker.exclusionReason(for: short) == .onlyUnusableNumbers)
        #expect(ranker.exclusionReason(for: long) == nil)
    }

    @Test
    func `a fax number alone is unusable`() {
        let contact = makeContact(
            first: "Sarah", last: "Johnson", phones: ["3125550142"], phoneLabels: ["_$!<WorkFax>!$_"]
        )
        #expect(ranker.exclusionReason(for: contact) == .onlyUnusableNumbers)
    }

    @Test(arguments: [
        ("Mom \u{1F54A}\u{FE0F}", ""),
        ("Dad RIP", ""),
        ("Dad R.I.P.", ""),
        ("In loving memory", "Grandma"),
        ("Grandpa", "(the late)"),
        ("Ex", "Jake"),
        ("Blocked", ""),
        ("Do not answer", ""),
        ("Don\u{2019}t answer", ""),
        ("Pat \u{1FAA6}", "Smith"),
        ("Pat \u{26B0}\u{FE0F}", "Smith"),
        ("Pat \u{26B1}\u{FE0F}", "Smith"),
        ("Deceased", "Pat"),
        ("Fallen", "Hero"),
    ])
    func `memorial and negative labels are excluded`(first: String, last: String) {
        let contact = makeContact(first: first, last: last, phones: ["3125550142"])
        #expect(ranker.exclusionReason(for: contact) == .memorialOrNegativeLabel)
    }

    @Test
    func `a memorial word in the nickname is excluded`() {
        let contact = makeContact(first: "Pat", last: "Smith", phones: ["3125550142"], nickname: "RIP")
        #expect(ranker.exclusionReason(for: contact) == .memorialOrNegativeLabel)
    }

    @Test(arguments: ["Alex", "Trip", "Exeter", "Ripley"])
    func `blocklist words only match whole words`(first: String) {
        let contact = makeContact(first: first, last: "Smith", phones: ["3125550142"])
        #expect(ranker.exclusionReason(for: contact) == nil)
    }

    @Test
    func `an excluded kin contact is never ranked`() {
        let ranked = ranker.rank([
            makeContact(first: "Mom \u{1F54A}\u{FE0F}", last: "", phones: ["3125550142"]),
            makeContact(first: "Dad RIP", last: "", phones: ["3125550143"]),
        ])
        #expect(ranked.isEmpty)
    }

    // MARK: - Boosts

    @Test
    func `a kin word is worth 50`() {
        let mom = ranker.rankedContact(for: makeContact(first: "Mom", last: "Lee", phones: ["3125550142"]))
        #expect(mom?.isKin == true)
        #expect(mom?.score == 50)
    }

    @Test
    func `Spanish kin words only count when the user prefers Spanish`() {
        let spanishRanker = ContactRanker(me: me, wordLists: .testing(["es"]))
        let abuela = makeContact(first: "Abuela", last: "Lee", phones: ["3125550142"])
        let tia = makeContact(first: "T\u{ED}a", last: "Lee", phones: ["3125550142"])

        #expect(spanishRanker.rankedContact(for: abuela)?.isKin == true)
        #expect(spanishRanker.rankedContact(for: tia)?.isKin == true)
        #expect(ranker.rankedContact(for: abuela)?.isKin == false)
    }

    @Test
    func `the name Tia is not kin for an English speaker`() {
        let tia = makeContact(first: "Tia", last: "Aunkst", phones: ["3125550142"])
        #expect(ranker.rankedContact(for: tia)?.isKin == false)
    }

    @Test
    func `English kin words still count when the user prefers Spanish`() {
        let spanishRanker = ContactRanker(me: me, wordLists: .testing(["es"]))
        let mom = makeContact(first: "Mom", last: "Lee", phones: ["3125550142"])
        #expect(spanishRanker.rankedContact(for: mom)?.isKin == true)
    }

    @Test
    func `kin words match whole words only`() {
        let johnson = ranker.rankedContact(for: makeContact(first: "Jo", last: "Johnson", phones: ["3125550142"]))
        let nickname = ranker.rankedContact(
            for: makeContact(first: "Pat", last: "Lee", phones: ["3125550142"], nickname: "Dad")
        )
        #expect(johnson?.isKin == false)
        #expect(nickname?.isKin == true)
    }

    @Test
    func `a photo birthday mobile number and shared surname each add 10`() {
        let contact = makeContact(
            first: "Sarah",
            last: "Witherspoon",
            phones: ["3125550142"],
            phoneLabels: ["_$!<Mobile>!$_"],
            hasPhoto: true,
            birthday: DateComponents(month: 4, day: 12)
        )
        #expect(ranker.rankedContact(for: contact)?.score == 40)
    }

    @Test
    func `an iPhone label counts as mobile`() {
        let contact = makeContact(first: "Sarah", last: "Lee", phones: ["3125550142"], phoneLabels: ["iPhone"])
        #expect(ranker.rankedContact(for: contact)?.score == 10)
    }

    @Test
    func `an empty last name never matches an empty own last name`() {
        let noNameRanker = ContactRanker(me: UserProfile(lastName: ""), wordLists: .testing())
        let contact = makeContact(first: "Mike", last: "", phones: ["3125550142"])
        #expect(noNameRanker.rankedContact(for: contact)?.score == -10)
    }

    @Test
    func `the shared surname ignores case and accents`() {
        let accented = ContactRanker(me: UserProfile(lastName: "Mu\u{F1}oz"), wordLists: .testing())
        let contact = makeContact(first: "Ana", last: "MUNOZ", phones: ["3125550142"])
        #expect(accented.rankedContact(for: contact)?.score == 10)
    }

    // MARK: - Penalties

    @Test
    func `a business word in the name or organization is worth minus 40`() {
        let inName = makeContact(first: "Joe", last: "Plumber", phones: ["3125550142"])
        let inOrganization = makeContact(
            first: "Joe", last: "Smith", phones: ["3125550142"], organizationName: "Smith Roofing LLC"
        )
        #expect(ranker.rankedContact(for: inName)?.score == -40)
        #expect(ranker.rankedContact(for: inOrganization)?.score == -40)
    }

    @Test
    func `a multi-word business phrase matches`() {
        let contact = makeContact(first: "Sam", last: "Front Desk", phones: ["3125550142"])
        #expect(ranker.rankedContact(for: contact)?.score == -40)
    }

    @Test(arguments: ["info@salon.com", "Support@acme.com", "no-reply@acme.com", "NoReply@acme.com"])
    func `a role-based email is worth minus 40`(email: String) {
        let contact = makeContact(first: "Sarah", last: "Johnson", emails: [email])
        #expect(ranker.rankedContact(for: contact)?.score == -40)
    }

    @Test
    func `a personal email is not a business signal`() {
        let contact = makeContact(first: "Sarah", last: "Johnson", emails: ["info.sarah@example.com"])
        #expect(ranker.rankedContact(for: contact)?.score == 0)
    }

    @Test(arguments: ["", "S", "S."])
    func `a thin last name is worth minus 10`(last: String) {
        let contact = makeContact(first: "Mike", last: last, phones: ["3125550142"])
        #expect(ranker.rankedContact(for: contact)?.score == -10)
    }

    @Test(arguments: ["Mike from gym", "Dana (work)", "Dana [work]"])
    func `a context tag is worth minus 10`(name: String) {
        let contact = makeContact(first: name, last: "Smith", phones: ["3125550142"])
        #expect(ranker.rankedContact(for: contact)?.score == -10)
    }

    @Test
    func `a trailing from with nothing after it is not a context tag`() {
        let contact = makeContact(first: "Mike From", last: "", phones: ["3125550142"])
        #expect(ranker.rankedContact(for: contact)?.score == -10)
    }

    @Test
    func `an email with nothing before the at sign is not role-based`() {
        let contact = makeContact(first: "Sarah", last: "Johnson", emails: ["@"])
        #expect(ranker.rankedContact(for: contact)?.score == 0)
    }

    @Test
    func `the word from alone is not a context tag`() {
        let contact = makeContact(first: "From", last: "Smith", phones: ["3125550142"])
        #expect(ranker.rankedContact(for: contact)?.score == 0)
    }

    // MARK: - Order

    @Test
    func `kin is first even when other contacts score higher`() {
        let mom = makeContact(id: "mom", first: "Mom", last: "", phones: ["3125550142"])
        let sarah = makeContact(
            id: "sarah",
            first: "Sarah",
            last: "Witherspoon",
            phones: ["3125550143"],
            phoneLabels: ["_$!<Mobile>!$_"],
            hasPhoto: true,
            birthday: DateComponents(month: 4, day: 12)
        )
        let ranked = ranker.rank([sarah, mom])
        #expect(ranked.map(\.id) == ["mom", "sarah"])
    }

    @Test
    func `scores sort high to low`() {
        let high = makeContact(id: "high", first: "Sarah", last: "Johnson", phones: ["3125550142"], hasPhoto: true)
        let middle = makeContact(id: "middle", first: "Mike", last: "", phones: ["3125550143"])
        let business = makeContact(id: "business", first: "Joe", last: "Plumber", phones: ["3125550144"])
        let ranked = ranker.rank([business, middle, high])
        #expect(ranked.map(\.id) == ["high", "middle", "business"])
    }

    @Test
    func `ties sort by name A to Z and then by identifier`() {
        let zed = makeContact(id: "1", first: "Zed", last: "Lee", phones: ["3125550142"])
        let amy = makeContact(id: "2", first: "Amy", last: "Lee", phones: ["3125550143"])
        let amyTwin = makeContact(id: "0", first: "Amy", last: "Lee", phones: ["3125550144"])
        let ranked = ranker.rank([zed, amy, amyTwin])
        #expect(ranked.map(\.id) == ["0", "2", "1"])
    }

    // MARK: - The heuristic's test cases

    @Test
    func `the heuristic's test cases land where it says`() {
        let contacts = [
            makeContact(id: "mom", first: "Mom", last: "", phones: ["3125550101"], phoneLabels: ["_$!<Mobile>!$_"]),
            makeContact(id: "memorial", first: "In loving memory", last: "Grandma", phones: ["3125550102"]),
            makeContact(id: "ex", first: "Ex", last: "Jake", phones: ["3125550103"]),
            makeContact(id: "tollFreeOnly", first: "Help", last: "Line", phones: ["+1-800-555-0100"]),
            makeContact(id: "tollFreePlusMobile", first: "Pat", last: "Doe", phones: ["8005550100", "3125550104"]),
            makeContact(id: "plumbing", first: "Joe's", last: "Plumbing", phones: ["3125550105"], isOrganization: true),
            makeContact(id: "infoEmail", first: "Dana", last: "Brown", emails: ["info@salon.com"]),
            makeContact(
                id: "sarah",
                first: "Sarah",
                last: "Johnson",
                phones: ["3125550106"],
                phoneLabels: ["_$!<Mobile>!$_"],
                hasPhoto: true,
                birthday: DateComponents(month: 4, day: 12)
            ),
            makeContact(id: "mike", first: "Mike", last: "", phones: ["3125550107"]),
            makeContact(id: "mikeFromGym", first: "Mike from gym", last: "", phones: ["3125550108"]),
            makeContact(id: "ownCard", first: "Ricky", last: "Witherspoon", phones: ["3125550199"]),
        ]

        let ranked = ranker.rank(contacts)

        #expect(ranked.map(\.id) == [
            "mom",
            "sarah",
            "tollFreePlusMobile",
            "mike",
            "mikeFromGym",
            "infoEmail",
        ])
        #expect(ranked.first?.isKin == true)
    }
}
