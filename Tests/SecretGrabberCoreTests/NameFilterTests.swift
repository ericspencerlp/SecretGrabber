import Testing
@testable import SecretGrabberCore

struct NameFilterTests {
    @Test func emptyFilterMatchesEverything() {
        #expect(NameFilter.matches(service: "anything", filter: ""))
        #expect(NameFilter.matches(service: "anything", filter: "   "))
    }

    @Test func containsIgnoresCase() {
        #expect(NameFilter.matches(service: "Dev-API-Token", filter: "api"))
        #expect(NameFilter.matches(service: "dev-api-token", filter: "API"))
    }

    @Test func nonMatchingIsExcluded() {
        #expect(!NameFilter.matches(service: "Dev-API-Token", filter: "prod"))
    }

    @Test func surroundingWhitespaceInFilterIsIgnored() {
        #expect(NameFilter.matches(service: "Dev-API-Token", filter: " api "))
    }
}
