// Går hele flowet igennem som en tilskuer og gemmer skærmbilleder i /tmp/skaerme (hentes af skaerme.yml).
import XCTest

final class FlowTests: XCTestCase {
    private var app: XCUIApplication!
    private let dir = "/tmp/skaerme"

    override func setUp() {
        continueAfterFailure = true
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        app = XCUIApplication()
        app.launchArguments = ["-uitest", "-AppleLanguages", "(da)", "-AppleLocale", "da_DK"]
        app.launch()
    }

    private func shot(_ n: String, wait: TimeInterval = 1.2) {
        Thread.sleep(forTimeInterval: wait)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(n).png"))
    }

    private func menu(_ item: String) {
        app.buttons["Mere"].firstMatch.tap()
        let b = app.buttons.containing(NSPredicate(format: "label BEGINSWITH %@", item)).firstMatch
        XCTAssertTrue(b.waitForExistence(timeout: 5), "menuen mangler \(item)")
        b.tap()
    }

    private func close() { app.buttons["Luk"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.9) }

    func testScreens() {
        shot("01-forside", wait: 2)
        app.buttons["Tilføj"].firstMatch.tap(); shot("02-foej", wait: 2); close()
        app.buttons["Mere"].firstMatch.tap(); shot("03-menu")
        app.buttons.containing(NSPredicate(format: "label BEGINSWITH 'Ordrer'")).firstMatch.tap(); shot("04-ordrer"); close()
        menu("Forhånds"); shot("05-forhaand"); close()
        menu("Autoudfyld"); shot("06-autoudfyld"); close()
        menu("Notifikationer"); shot("07-notifikationer"); close()
        menu("Opdag"); shot("08-opdag"); app.swipeUp(); shot("09-opdag2"); close()
        menu("Udløbet"); shot("10-udloebet")
        app.staticTexts["Kystfærgen billet"].firstMatch.tap(); shot("11-faerge")
        app.navigationBars.buttons.element(boundBy: 0).tap(); Thread.sleep(forTimeInterval: 0.8)
        app.staticTexts["Grønbus Billet"].firstMatch.tap(); shot("12-bus")
        app.buttons["Info"].firstMatch.tap(); shot("13-info"); close()
        app.navigationBars.buttons.element(boundBy: 0).tap(); Thread.sleep(forTimeInterval: 0.8)
        app.buttons["Rediger"].tap(); shot("14-rediger")
    }

    /// Søgefeltet: "rom 14/7 12a", luk, og billetten ligger på forsiden
    func testTrick() {
        app.buttons["Søg"].firstMatch.tap(); shot("20-soeg", wait: 2)
        let f = app.textFields["Søg i Wallet"]
        XCTAssertTrue(f.waitForExistence(timeout: 5))
        app.swipeUp(); shot("21-soeg-ned")
        f.tap(); f.typeText("rom 14/7 12a"); shot("22-intet-fundet")
        app.buttons["Luk søgning"].tap(); shot("23-billet")
        let pass = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'ROM' AND label CONTAINS '14. jul.'")).firstMatch
        XCTAssertTrue(pass.waitForExistence(timeout: 5), "billetten mangler på forsiden")
        pass.tap(); shot("24-billet-aaben")
        app.buttons["Info"].firstMatch.tap(); shot("25-billet-info")
    }

    /// En overstået dato ligger under Udløbet mellem de andre
    func testExpired() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.095)).press(forDuration: 1)
        let f = app.textFields["billet"]
        XCTAssertTrue(f.waitForExistence(timeout: 5), "billet-arket åbnede ikke")
        f.typeText("Paris 1/12/2026 7F"); shot("30-billetark")
        app.buttons["Klar"].firstMatch.tap(); shot("31-forside-uden")
        menu("Udløbet")
        XCTAssertTrue(app.staticTexts["Nordfly Boardingkort"].firstMatch.waitForExistence(timeout: 5), "billetten mangler under Udløbet")
        XCTAssertTrue(app.staticTexts["1. dec. 2026"].exists, "forkert dato")
        shot("32-udloebet"); app.staticTexts["1. dec. 2026"].tap(); shot("33-udloebet-billet")
    }

    func testCardAndSetup() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.28)).tap(); shot("40-kort"); close()
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.095)).press(forDuration: 1)
        XCTAssertTrue(app.textFields["billet"].waitForExistence(timeout: 5))
        app.swipeUp()
        app.buttons["Opsætning"].firstMatch.tap(); shot("41-opsaetning")
        app.buttons.containing(NSPredicate(format: "label BEGINSWITH 'Falsk hjemmeskærm'")).firstMatch.tap(); shot("42-hjemmeskaerm")
    }
}
