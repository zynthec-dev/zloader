import XCTest

final class ContainerUITests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "com.zynthec.zLoader")

    override func setUpWithError() throws {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        let denyNotifications = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons
            .matching(NSPredicate(format: "label IN %@", ["Nicht erlauben", "Don’t Allow", "Don't Allow"])).firstMatch
        if denyNotifications.waitForExistence(timeout: 2) { denyNotifications.tap() }
    }

    func test001OnboardingAndContainerPages() throws {
        for _ in 0..<8 {
            if app.tabBars.buttons["Apps"].exists { break }
            let labels = ["Open zLoader", "zLoader öffnen", "Continue Without Apple Account", "Ohne Apple-Account fortfahren",
                          "Ohne Apple-Konto fortfahren", "Set Up Later", "Später einrichten", "Get Started", "Los geht’s", "Los geht's", "Continue", "Weiter"]
            guard let button = labels.map({ app.buttons[$0] }).first(where: { $0.exists && $0.isHittable && $0.isEnabled }) else {
                // Startup now correctly keeps inert tabs out of accessibility
                // until the fade is finished. An onboarded app has no action.
                if app.tabBars.buttons["Apps"].waitForExistence(timeout: 15) { break }
                attach("onboarding-blocked")
                print("Visible buttons: " + app.buttons.allElementsBoundByIndex.map(\.label).joined(separator: " | "))
                print(app.debugDescription)
                XCTFail("Onboarding has no expected navigation action")
                return
            }
            button.tap()
        }
        XCTAssertTrue(app.tabBars.buttons["Apps"].waitForExistence(timeout: 15))
        app.tabBars.buttons["Apps"].tap()
        let pages = app.segmentedControls["my-apps-pages"]
        XCTAssertTrue(pages.waitForExistence(timeout: 10))
        attach("installed-app-grid")
        pages.buttons["App-Container"].tap()
        XCTAssertTrue(app.buttons["Container sortieren"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label IN %@", ["Install App", "App installieren"])).count, 1)
        attach("container-page")
        pages.buttons["Auf dem Gerät"].tap()
        XCTAssertFalse(app.buttons["discover-ipa-library"].exists)
        app.swipeLeft()
        XCTAssertTrue(pages.buttons["App-Container"].isSelected)
        app.swipeRight()
        XCTAssertTrue(pages.buttons["Auf dem Gerät"].isSelected)
        app.tabBars.buttons["Startseite"].tap()
        XCTAssertTrue(app.buttons["discover-ipa-library"].waitForExistence(timeout: 5))
        app.buttons["discover-ipa-library"].tap()
        attach("discover-ipa-library")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        openSettings()
        let container = app.staticTexts["Container-Einstellungen"].firstMatch
        for _ in 0..<8 where !container.isHittable { app.swipeUp() }
        XCTAssertTrue(container.waitForExistence(timeout: 5))
        container.tap()
        XCTAssertFalse(app.buttons["Identität übernehmen"].exists)
        XCTAssertFalse(app.buttons["Container-Quellen"].exists)
        XCTAssertTrue(app.buttons["container-jitless-diagnostics"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts.matching(identifier: "Container-Einstellungen").count, 1)
        XCTAssertLessThan(app.navigationBars["Container-Einstellungen"].frame.height, 60)
        attach("container-settings-simplified")
        let identity = app.buttons["container-device-identity-settings"]
        XCTAssertTrue(identity.waitForExistence(timeout: 10))
        identity.tap()
        XCTAssertTrue(app.buttons["container-regenerate-device-identity"].waitForExistence(timeout: 10))
        attach("container-device-identity")
    }

    func test002IPAChoiceAndContainerImport() throws {
        app.tabBars.buttons["Apps"].tap()
        for name in ["Alpha", "Beta", "Legacy"] {
            let pages = app.segmentedControls["my-apps-pages"]
            XCTAssertTrue(pages.waitForExistence(timeout: 15))
            pages.buttons["App-Container"].tap()
            if app.otherElements["container-app-info-de.zloader.acceptance." + name.lowercased()].exists { continue }
            let install = app.buttons.matching(NSPredicate(format: "label IN %@", ["Install App", "App installieren"])).firstMatch
            XCTAssertTrue(install.waitForExistence(timeout: 10))
            install.tap()
            let files = app.buttons.matching(NSPredicate(format: "label IN %@", ["Choose from Files", "Aus Dateien wählen"])).firstMatch
            if files.waitForExistence(timeout: 3) { files.tap() }
            let browse = app.buttons.matching(NSPredicate(format: "label IN %@", ["Browse", "Durchsuchen"])).firstMatch
            if browse.waitForExistence(timeout: 3) { browse.tap() }
            let local = app.staticTexts.matching(NSPredicate(format: "label IN %@", ["On My iPhone", "Auf meinem iPhone"])).firstMatch
            if local.waitForExistence(timeout: 3) { local.tap() }
            let folder = app.staticTexts["zLoader"].firstMatch
            if folder.waitForExistence(timeout: 3) { folder.tap() }
            let file = app.staticTexts.matching(NSPredicate(format: "label IN %@", [name, name + ".ipa"])).firstMatch
            guard file.waitForExistence(timeout: 8) else {
                attach("ipa-picker"); print(app.debugDescription); XCTFail("Fixture IPA not visible"); return
            }
            let fileCell = app.cells.matching(NSPredicate(format: "identifier == %@", name + ".ipa, ipa")).firstMatch
            if fileCell.exists {
                fileCell.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()
            } else { file.tap() }
            let device = app.buttons["install-destination-device"]
            let container = app.buttons["install-destination-container"]
            XCTAssertTrue(device.waitForExistence(timeout: 10))
            XCTAssertTrue(container.exists)
            XCTAssertTrue(device.isEnabled)
            XCTAssertLessThan(app.navigationBars["Installation wählen"].frame.minY, app.frame.height * 0.1)
            attach("ipa-destination-" + name)
            container.tap()
            let info = app.otherElements["container-app-info-de.zloader.acceptance." + name.lowercased()]
            XCTAssertTrue(info.waitForExistence(timeout: 20))
            XCTAssertTrue(app.segmentedControls["my-apps-pages"].buttons["App-Container"].isSelected)
        }
        attach("two-container-apps")
    }

    func test003VirtualIdentityAndInternalBrowserCallbacks() throws {
        let sharedID = selectIdentity(virtual: true)
        launchContainer("alpha")
        XCTAssertEqual(app.staticTexts["fixture-title"].label, "Alpha")
        XCTAssertEqual(app.staticTexts["fixture-idfv"].label, sharedID)
        XCTAssertEqual(app.staticTexts["fixture-product-type"].label, "iPhone17,2")
        XCTAssertEqual(app.staticTexts["fixture-uname"].label, "iPhone17,2")
        for browser in ["WK", "Safari", "ASSession", "ASCallback", "Wrapper"] {
            app.buttons["fixture-login-" + browser].tap()
            let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
            let allow = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["Continue", "Fortfahren"])).firstMatch
            if allow.waitForExistence(timeout: 2) { allow.tap() }
            let finish = app.links["Finish fixture login"].firstMatch
            XCTAssertTrue(finish.waitForExistence(timeout: 15))
            finish.tap()
            let callback = app.staticTexts["fixture-callback"]
            expectation(for: NSPredicate(format: "label CONTAINS %@", "state=acceptance"), evaluatedWith: callback)
            waitForExpectations(timeout: 15)
            XCTAssertTrue(callback.label.contains("code=synthetic"))
            XCTAssertEqual(XCUIApplication(bundleIdentifier: "de.zloader.acceptance.nativecollision").state, .notRunning)
            attach("internal-callback-" + browser)
        }
        app.terminate(); app.launch()
        launchContainer("beta")
        XCTAssertEqual(app.staticTexts["fixture-title"].label, "Beta")
        XCTAssertEqual(app.staticTexts["fixture-idfv"].label, sharedID)
        app.terminate(); app.launch()
        _ = selectIdentity(virtual: true)
        app.buttons["container-regenerate-device-identity"].tap()
        app.buttons["Neu erstellen"].tap()
        let newID = app.staticTexts["container-shared-idfv"].label
        XCTAssertNotEqual(newID, sharedID)
        app.terminate(); app.launch()
        launchContainer("alpha")
        XCTAssertEqual(app.staticTexts["fixture-idfv"].label, newID)
        XCTAssertGreaterThan(Int(app.staticTexts["fixture-launch-count"].label) ?? 0, 1)
        app.terminate(); app.launch()
        _ = selectIdentity(virtual: false)
        app.terminate(); app.launch()
        launchContainer("alpha")
        XCTAssertNotEqual(app.staticTexts["fixture-idfv"].label, newID)
        XCTAssertNotEqual(app.staticTexts["fixture-product-type"].label, "iPhone17,2")
        attach("container-host-identity")
    }

    func test004HomeScreenShortcutActions() throws {
        app.tabBars.buttons["Apps"].tap()
        let pages = app.segmentedControls["my-apps-pages"]
        XCTAssertTrue(pages.waitForExistence(timeout: 15))
        pages.buttons["App-Container"].tap()
        let info = app.otherElements["container-app-info-de.zloader.acceptance.alpha"]
        XCTAssertTrue(info.waitForExistence(timeout: 10))
        info.press(forDuration: 1)
        app.buttons["Zum Home-Bildschirm hinzufügen"].tap()
        app.buttons["Start-URL kopieren"].tap()
        // The harness verifies this synthetic URL with simctl pbpaste. iOS
        // correctly denies another app (the XCTest runner) direct clipboard access.
        info.press(forDuration: 1)
        app.buttons["Zum Home-Bildschirm hinzufügen"].tap()
        app.buttons["Verknüpfung erstellen"].tap()
        app.buttons["Hell"].tap()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        XCTAssertTrue(app.links["Profil laden"].waitForExistence(timeout: 15))
        let close = app.buttons.matching(NSPredicate(format: "label IN %@", ["Schließen", "Fertig", "Done", "Abbrechen"])).firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 10))
        XCTAssertFalse(app.alerts["Fehler"].exists)
        attach("home-screen-shortcut-configuration")
        close.tap()
    }

    func test005SharedPlusAndURLField() throws {
        app.tabBars.buttons["Apps"].tap()
        let pages = app.segmentedControls["my-apps-pages"]
        pages.buttons["App-Container"].tap()
        let plus = app.buttons.matching(NSPredicate(format: "label IN %@", ["Install App", "App installieren"])).firstMatch
        plus.tap()
        app.buttons.matching(NSPredicate(format: "label IN %@", ["Install from URL", "Von URL installieren"])).firstMatch.tap()
        let field = app.alerts.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("https://example.com/app.ipa")
        XCTAssertEqual(field.value as? String, "https://example.com/app.ipa")
        attach("rounded-url-input")
        app.alerts.buttons.matching(NSPredicate(format: "label IN %@", ["Cancel", "Abbrechen"])).firstMatch.tap()
        XCTAssertTrue(pages.buttons["App-Container"].isSelected)
    }

    func test007LegacyWrappedBrowserCallback() throws {
        launchContainer("legacy")
        XCTAssertEqual(app.staticTexts["fixture-title"].label, "Legacy")
        app.buttons["fixture-login-Wrapper"].tap()
        let finish = app.links["Finish fixture login"].firstMatch
        XCTAssertTrue(finish.waitForExistence(timeout: 15))
        finish.tap()
        let callback = app.staticTexts["fixture-callback"]
        expectation(for: NSPredicate(format: "label CONTAINS %@", "state=acceptance"), evaluatedWith: callback)
        waitForExpectations(timeout: 15)
        XCTAssertTrue(callback.label.contains("code=synthetic"))
        XCTAssertEqual(XCUIApplication(bundleIdentifier: "de.zloader.acceptance.nativecollision").state, .notRunning)
        attach("legacy-wrapper-callback")
    }

    func test006VirtualMultitasking() throws {
        app.tabBars.buttons["Apps"].tap()
        let pages = app.segmentedControls["my-apps-pages"]
        XCTAssertTrue(pages.waitForExistence(timeout: 15))
        pages.buttons["App-Container"].tap()
        let info = app.otherElements["container-app-info-de.zloader.acceptance.alpha"]
        XCTAssertTrue(info.waitForExistence(timeout: 10))
        info.press(forDuration: 1)
        app.buttons["Multitasking"].tap()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        XCTAssertTrue(app.staticTexts["fixture-title"].waitForExistence(timeout: 20))
        XCTAssertEqual(app.staticTexts["fixture-title"].label, "Alpha")
        app.buttons["Container-Fenstergröße ändern"].firstMatch.tap()
        app.buttons["Container-Fenstergröße ändern"].firstMatch.tap()
        app.buttons["Container minimieren"].firstMatch.tap()
        let beta = app.otherElements["container-app-info-de.zloader.acceptance.beta"]
        XCTAssertTrue(beta.waitForExistence(timeout: 10))
        beta.press(forDuration: 1)
        XCTAssertTrue(app.buttons["Mit JIT starten"].exists)
        app.buttons["Multitasking"].tap()
        let betaTitle = app.staticTexts.matching(NSPredicate(format: "identifier == %@ AND label == %@", "fixture-title", "Beta")).firstMatch
        XCTAssertTrue(betaTitle.waitForExistence(timeout: 20))
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 5))
        attach("container-virtual-multitasking-two-guests")
        app.buttons["Container schließen"].firstMatch.tap()
    }

    func test008SettingsOrderAndSingleBackNavigation() throws {
        // Exercise settings on an onboarded app independently of device pairing.
        app.terminate()
        app.launchArguments += ["-hasCompletedOnboarding", "YES", "-zLoader.collapsedSettingsSections", "()"]
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        // The unfolded simulator exposes the vertical tab strip as buttons,
        // while an ordinary phone exposes the same actions inside a TabBar.
        let settings = app.buttons["Einstellungen"].firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 20))
        settings.tap()
        let developer = app.cells["settings-developer-options"]
        let container = app.cells["settings-container"]
        let customizations = app.cells["settings-user-customizations"]
        XCTAssertTrue(customizations.waitForExistence(timeout: 10))
        attach("settings088-customizations-first")
        let advanced = app.cells["settings-category-advancedSettings"]
        for _ in 0..<10 where !advanced.isHittable { app.swipeUp() }
        advanced.tap()
        for _ in 0..<6 where !container.isHittable { app.swipeUp() }
        attach("settings084-menu-before-check")
        print("Settings rows: developer=\(developer.exists)/\(developer.isHittable), container=\(container.exists)/\(container.isHittable), custom=\(customizations.exists)/\(customizations.isHittable)")
        if !container.exists || !customizations.exists { print(app.debugDescription) }
        XCTAssertTrue(developer.exists && container.isHittable)
        XCTAssertEqual(app.cells.matching(identifier: "settings-container").count, 1)
        XCTAssertLessThan(container.frame.midY, developer.frame.midY)
        attach("settings084-menu-order")

        container.tap()
        XCTAssertTrue(app.buttons["container-settings-back"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.navigationBars.count, 1)
        XCTAssertEqual(app.navigationBars.buttons.count, 1)
        XCTAssertFalse(app.staticTexts["Mehrere LiveContainer"].exists)
        XCTAssertFalse(app.staticTexts["Multiple LiveContainers"].exists)
        attach("settings084-container-root")

        app.buttons["container-device-identity-settings"].tap()
        XCTAssertTrue(app.buttons["container-regenerate-device-identity"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.navigationBars.count, 1)
        XCTAssertEqual(app.navigationBars.buttons.count, 1)
        XCTAssertFalse(app.buttons["container-settings-back"].exists)
        attach("settings084-identity-single-back")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["container-settings-back"].waitForExistence(timeout: 5))

        app.buttons["container-jitless-diagnostics"].tap()
        XCTAssertEqual(app.navigationBars.count, 1)
        XCTAssertEqual(app.navigationBars.buttons.count, 1)
        attach("settings084-diagnostics-single-back")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["container-settings-back"].tap()
        XCTAssertTrue(container.waitForExistence(timeout: 5))
        XCTAssertEqual(app.navigationBars.count, 1)
        app.navigationBars.buttons.firstMatch.tap()
        for _ in 0..<10 where !customizations.isHittable { app.swipeDown() }
        customizations.tap()
        // UIKit exposes the destination bar after its push transition completes.
        let customizationBack = app.navigationBars.buttons.firstMatch
        XCTAssertTrue(customizationBack.waitForExistence(timeout: 5))
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "isHittable == true"), object: customizationBack)], timeout: 5), .completed)
        XCTAssertEqual(app.navigationBars.count, 1)
        XCTAssertEqual(app.navigationBars.buttons.count, 1)
        XCTAssertFalse(app.buttons["Appearance"].exists)
        XCTAssertFalse(app.buttons["Darstellung"].exists)
        attach("settings087-user-customizations")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(customizations.waitForExistence(timeout: 5))
    }

    func test012CollapsibleSettingsAndAppearance() throws {
        app.terminate()
        app.launchArguments += ["-hasCompletedOnboarding", "YES", "-zLoader.appearance", "light"]
        app.launch()
        openSettings()
        let appearance = app.cells["settings-appearance"]
        for _ in 0..<8 where !appearance.isHittable { app.swipeUp() }
        appearance.tap()
        XCTAssertTrue(app.buttons["appearance-mode"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["settings-change-app-icon"].exists)
        XCTAssertTrue(app.switches["appearance-tab-labels"].exists)
        attach("settings088-native-appearance")
        app.buttons["appearance-mode"].tap()
        app.buttons["Dunkel"].tap()
        attach("settings088-native-appearance-dark")
        app.buttons["appearance-mode"].tap()
        app.buttons["Automatisch"].tap()
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.cells["settings-user-customizations"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["settings-section-display"].exists)
        XCTAssertFalse(app.buttons["settings-section-appRefresh"].exists)
    }

    func test018AccountSigningAndSettingsGroups() throws {
        app.terminate()
        app.launchArguments += ["-hasCompletedOnboarding", "YES", "-zLoader.appearance", "light"]
        app.launch()
        openSettings()
        let account = app.otherElements["Account & Signierung"].firstMatch
        let certificates = app.cells["settings-signing-identities"]
        let customizations = app.cells["settings-user-customizations"]
        let appearance = app.cells["settings-appearance"]
        XCTAssertTrue(account.waitForExistence(timeout: 10))
        XCTAssertTrue(customizations.exists)
        XCTAssertLessThan(account.frame.minY, certificates.frame.minY)
        XCTAssertGreaterThan(customizations.frame.minY, certificates.frame.maxY)
        XCTAssertEqual(appearance.frame.minY, customizations.frame.maxY, accuracy: 2)
        XCTAssertEqual(app.cells.matching(identifier: "settings-signing-identities").count, 1)
        attach("settings0811-account-and-settings-groups-light")
        appearance.tap()
        app.buttons["appearance-mode"].tap()
        app.buttons["Dunkel"].tap()
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(account.waitForExistence(timeout: 5))
        attach("settings0811-account-and-settings-groups-dark")
    }

    func test019SystemIconAndTabLabels() throws {
        app.terminate()
        app.launchEnvironment["ZLOADER_TAB_LABEL_AUDIT"] = "1"
        app.launchArguments += ["-hasCompletedOnboarding", "YES"]
        app.launch()
        XCTAssertTrue(app.buttons["main-tab-2"].firstMatch.waitForExistence(timeout: 15))
        openSettings()
        let appearance = app.cells["settings-appearance"]
        for _ in 0..<8 where !appearance.isHittable { app.swipeUp() }
        appearance.tap()
        XCTAssertFalse(app.buttons["settings-change-app-icon"].exists)
        let labels = app.switches["appearance-tab-labels"]
        XCTAssertTrue(labels.waitForExistence(timeout: 10))
        XCTAssertLessThan(app.buttons["appearance-language"].frame.minY, app.buttons["appearance-mode"].frame.minY)
        if labels.value as? String == "1" { labels.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap() }
        expectation(for: NSPredicate(format: "value == %@", "0"), evaluatedWith: labels)
        waitForExpectations(timeout: 5)
        expectation(for: NSPredicate(format: "value == %@", "|||"), evaluatedWith: app.tabBars.firstMatch)
        waitForExpectations(timeout: 5)
        attach("ui0814-tab-labels-hidden")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["main-tab-2"].firstMatch.waitForExistence(timeout: 15))
        XCTAssertEqual(app.buttons["main-tab-2"].firstMatch.label, "Apps")
        expectation(for: NSPredicate(format: "value == %@", "|||"), evaluatedWith: app.tabBars.firstMatch)
        waitForExpectations(timeout: 5)
        for index in [0, 1, 2, 3, 0] {
            app.buttons["main-tab-\(index)"].firstMatch.tap()
            XCTAssertEqual(app.tabBars.firstMatch.value as? String, "|||")
        }
        attach("ui0814-tab-labels-hidden-after-relaunch-and-all-tabs")
        openSettings()
        for _ in 0..<8 where !appearance.isHittable { app.swipeUp() }
        appearance.tap()
        XCTAssertEqual(labels.value as? String, "0")
        labels.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        expectation(for: NSPredicate(format: "value == %@", "1"), evaluatedWith: labels)
        waitForExpectations(timeout: 5)
        expectation(for: NSPredicate(format: "value == %@", "Startseite|Quellen|Apps|Einstellungen"), evaluatedWith: app.tabBars.firstMatch)
        waitForExpectations(timeout: 5)
        attach("ui0814-tab-labels-restored")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["main-tab-0"].firstMatch.waitForExistence(timeout: 15))
        XCTAssertEqual(app.tabBars.firstMatch.value as? String, "Startseite|Quellen|Apps|Einstellungen")
        app.launchEnvironment.removeValue(forKey: "ZLOADER_TAB_LABEL_AUDIT")
    }

    func test020NativeAuthenticationScreens() throws {
        for mode in ["login", "code", "instructions", "splash"] {
            for appearance in ["light", "dark"] {
                app.terminate()
                app.launchEnvironment["ZLOADER_UI_PREVIEW"] = mode
                app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-zLoader.appearance", appearance]
                app.launch()
                switch mode {
                case "login":
                    XCTAssertTrue(app.textFields["auth-email"].waitForExistence(timeout: 10))
                    XCTAssertTrue(app.secureTextFields["auth-password"].exists)
                    XCTAssertTrue(app.buttons["Anmelden"].exists)
                    XCTAssertFalse(app.staticTexts["Sign In"].exists)
                    app.textFields["auth-email"].tap()
                    app.textFields["auth-email"].typeText("test@example.invalid")
                    app.secureTextFields["auth-password"].tap()
                    app.secureTextFields["auth-password"].typeText(" ui-test ")
                    XCTAssertTrue(app.buttons["auth-sign-in"].isEnabled)
                case "code":
                    let code = app.textFields["auth-verification-code"]
                    XCTAssertTrue(code.waitForExistence(timeout: 10))
                    let submit = app.buttons["auth-verification-continue"]
                    XCTAssertFalse(submit.isEnabled)
                    code.tap()
                    code.typeText("12345")
                    XCTAssertFalse(submit.isEnabled)
                    code.typeText("6")
                    XCTAssertTrue(submit.isEnabled)
                case "instructions":
                    XCTAssertTrue(app.buttons["auth-instructions-done"].waitForExistence(timeout: 10))
                    XCTAssertTrue(app.buttons["Verstanden"].isHittable)
                    XCTAssertFalse(app.buttons["Got it"].exists)
                default:
                    XCTAssertTrue(app.descendants(matching: .any)["splash-screen"].firstMatch.waitForExistence(timeout: 10))
                    XCTAssertFalse(app.tabBars.firstMatch.exists)
                    XCTAssertFalse(app.buttons.firstMatch.exists)
                }
                attach("ui0812-" + mode + "-" + appearance)
                if mode == "code" {
                    app.buttons["auth-verification-continue"].tap()
                    XCTAssertTrue(app.staticTexts["Submitted"].waitForExistence(timeout: 5))
                }
                if mode == "instructions" {
                    app.buttons["auth-instructions-done"].tap()
                    XCTAssertTrue(app.staticTexts["Done"].waitForExistence(timeout: 5))
                }
            }
        }
        app.launchEnvironment.removeValue(forKey: "ZLOADER_UI_PREVIEW")
    }

    func test021MainTabsInBothAppearances() throws {
        for appearance in ["light", "dark"] {
            app.terminate()
            app.launchEnvironment.removeValue(forKey: "ZLOADER_UI_PREVIEW")
            app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-hasCompletedOnboarding", "YES", "-zLoader.appearance", appearance]
            app.launch()
            XCTAssertTrue(app.tabBars.buttons["Apps"].waitForExistence(timeout: 15))
            for tab in ["Startseite", "Quellen", "Apps", "Einstellungen"] {
                app.tabBars.buttons[tab].tap()
                attach("ui0813-" + tab + "-" + appearance)
                if tab == "Apps" {
                    let pages = app.segmentedControls["my-apps-pages"]
                    XCTAssertTrue(pages.buttons["Auf dem Gerät"].exists)
                    XCTAssertTrue(pages.buttons["App-Container"].exists)
                    pages.buttons["App-Container"].tap()
                    attach("ui0812-containers-" + appearance)
                    pages.buttons["Auf dem Gerät"].tap()
                }
            }
            openSettings()
            attach("ui0812-Einstellungen-" + appearance)
        }
    }

    func test022AccessibilityTextAndOnboarding() throws {
        for mode in ["instructions", "code", "onboarding"] {
            app.terminate()
            app.launchEnvironment["ZLOADER_UI_PREVIEW"] = mode
            app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-zLoader.onboarding.currentStep", "0", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
            app.launch()
            if mode == "instructions" {
                XCTAssertTrue(app.buttons["auth-instructions-done"].waitForExistence(timeout: 10))
                XCTAssertTrue(app.buttons["auth-instructions-done"].isHittable)
            } else if mode == "code" {
                XCTAssertTrue(app.textFields["auth-verification-code"].waitForExistence(timeout: 10))
                app.buttons["auth-verification-cancel"].tap()
                XCTAssertTrue(app.staticTexts["Cancelled"].waitForExistence(timeout: 5))
            }
            attach("ui0812-accessibility-" + mode)
        }
        app.terminate()
        app.launchEnvironment.removeValue(forKey: "ZLOADER_UI_PREVIEW")
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-hasCompletedOnboarding", "YES", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        XCTAssertTrue(app.buttons["main-tab-2"].firstMatch.waitForExistence(timeout: 15))
        app.buttons["main-tab-2"].firstMatch.tap()
        let menu = app.buttons["my-apps-page-menu"]
        XCTAssertTrue(menu.waitForExistence(timeout: 10))
        menu.tap()
        app.buttons["App-Container"].tap()
        XCTAssertTrue(menu.label.contains("App-Container"))
        attach("ui0812-accessibility-container-page")
    }

    func test023ProductionLoginAndHelpNavigation() throws {
        app.terminate()
        app.launchEnvironment.removeValue(forKey: "ZLOADER_UI_PREVIEW")
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-hasCompletedOnboarding", "YES"]
        app.launch()
        openSettings()
        let signIn = app.cells["settings-sign-in"]
        XCTAssertTrue(signIn.waitForExistence(timeout: 10))
        signIn.tap()
        XCTAssertTrue(app.textFields["auth-email"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.secureTextFields["auth-password"].exists)
        attach("ui0812-production-apple-sign-in")
        app.buttons["auth-close"].tap()
        XCTAssertTrue(signIn.waitForExistence(timeout: 10))
        let help = app.staticTexts["So funktioniert es"].firstMatch
        for _ in 0..<8 where !help.isHittable { app.swipeUp() }
        help.tap()
        XCTAssertTrue(app.navigationBars["So funktioniert es"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["auth-instructions-done"].exists)
        attach("ui0812-production-help")
    }

    func test013SelectingCurrentAppKeepsItInForeground() throws {
        app.terminate()
        app.launchArguments += ["-hasCompletedOnboarding", "YES"]
        app.launch()
        app.buttons["Apps"].firstMatch.tap()
        let host = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "zLoader\n")).firstMatch
        XCTAssertTrue(host.waitForExistence(timeout: 10))
        host.tap()
        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertFalse(app.staticTexts["Vorgang fehlgeschlagen"].exists)
        attach("settings087-current-host-launch")
    }

    func test014SettingsSubmenusAndOpenSourceCredits() throws {
        app.terminate()
        // Obsolete expansion preferences must not hide any navigation row.
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-hasCompletedOnboarding", "YES", "-zLoader.collapsedSettingsSections", "(7,9,10)"]
        app.launch()
        openSettings()
        let certificates = app.cells["settings-signing-identities"]
        XCTAssertTrue(certificates.waitForExistence(timeout: 10))
        XCTAssertEqual(app.cells.matching(identifier: "settings-signing-identities").count, 1)
        certificates.tap()
        XCTAssertTrue(app.buttons["certificates-add"].waitForExistence(timeout: 10))
        app.buttons["signing-root-back"].tap()
        let advanced = app.cells["settings-category-advancedSettings"]
        for _ in 0..<8 where !advanced.isHittable { app.swipeUp() }
        XCTAssertTrue(advanced.isHittable)
        XCTAssertFalse(app.buttons["settings-section-advancedSettings"].exists)
        XCTAssertFalse(app.cells["settings-container"].exists)
        attach("settings089-advanced-navigation-group")
        advanced.tap()
        XCTAssertTrue(app.cells["settings-container"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.cells["settings-developer-options"].exists)
        XCTAssertFalse(app.cells["settings-appearance"].exists)
        attach("settings089-advanced-submenu")
        app.navigationBars.buttons.firstMatch.tap()
        let diagnostics = app.cells["settings-category-diagnostics"]
        XCTAssertTrue(diagnostics.waitForExistence(timeout: 5))
        diagnostics.tap()
        XCTAssertTrue(app.cells["settings-diagnostics-healthCheck"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.cells["settings-developer-options"].exists)
        attach("settings089-diagnostics-submenu")
        // Original storyboard segue must still open the existing error log.
        app.cells["settings-diagnostics-errorLog"].tap()
        XCTAssertTrue(app.navigationBars.buttons.firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.cells["settings-diagnostics-healthCheck"].isHittable)
        app.navigationBars.buttons.firstMatch.tap()
        app.navigationBars.buttons.firstMatch.tap()
        let credits = app.cells["settings-category-credits"]
        for _ in 0..<8 where !credits.isHittable { app.swipeUp() }
        credits.tap()
        let live = app.buttons["credits-component-LiveContainer"]
        XCTAssertTrue(live.waitForExistence(timeout: 10))
        attach("settings089-credits-projects")
        live.tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Duy Tran")).firstMatch.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "GNU AFFERO GENERAL PUBLIC LICENSE")).firstMatch.exists)
        attach("settings089-livecontainer-original-license")
        app.navigationBars.buttons.firstMatch.tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("litehook")
        let litehook = app.buttons["credits-component-litehook"]
        XCTAssertTrue(litehook.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["credits-component-LiveContainer"].exists)
        attach("settings089-filtered-credits")
        litehook.tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Permission is hereby granted")).firstMatch.waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()
        // Native active search first offers Close; finish search before leaving.
        let closeSearch = app.navigationBars.buttons["Schließen"]
        if closeSearch.exists { closeSearch.tap() }
        let rootBack = app.navigationBars.buttons["BackButton"]
        XCTAssertTrue(rootBack.waitForExistence(timeout: 5))
        rootBack.tap()
        XCTAssertTrue(credits.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["settings-section-credits"].exists)
    }

    func test015LocalizedTabOrder() throws {
        for (language, locale, expected) in [("de", "de_DE", ["Startseite", "Quellen", "Apps", "Einstellungen"]), ("en", "en_US", ["Home", "Sources", "Apps", "Settings"])] {
            app.terminate()
            app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", locale, "-hasCompletedOnboarding", "YES"]
            app.launch()
            let tabs = (0..<4).map { app.buttons["main-tab-\($0)"].firstMatch }
            XCTAssertTrue(tabs[0].waitForExistence(timeout: 20))
            for index in 0..<4 { XCTAssertEqual(tabs[index].label, expected[index]) }
            for index in 0..<3 { XCTAssertLessThan(tabs[index].frame.midX, tabs[index + 1].frame.midX) }
            XCTAssertEqual(tabs[2].label, "Apps")
            tabs[0].tap()
            XCTAssertTrue(app.buttons["discover-ipa-library"].waitForExistence(timeout: 10))
            XCTAssertFalse(app.tabBars.buttons["News"].exists)
            tabs[2].tap()
            XCTAssertFalse(app.buttons["my-apps-settings"].exists)
            XCTAssertTrue(app.buttons["my-apps-add"].waitForExistence(timeout: 10))
            tabs[3].tap()
            XCTAssertTrue(app.cells["settings-signing-identities"].waitForExistence(timeout: 10))
            attach("tabs0813-\(language)")
        }
    }

    func test016NativeSwitchKeepsItsStoredValue() throws {
        app.terminate()
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-hasCompletedOnboarding", "YES"]
        app.launch()
        openSettings()
        let idle = app.switches["Automatische Sperre verhindern"]
        for _ in 0..<8 where !idle.isHittable { app.swipeUp() }
        XCTAssertTrue(idle.isHittable)
        let idleCell = app.cells.containing(.switch, identifier: "Automatische Sperre verhindern").firstMatch
        XCTAssertGreaterThan(idle.frame.minX, idleCell.frame.midX)
        XCTAssertLessThanOrEqual(idle.frame.maxX, idleCell.frame.maxX)
        XCTAssertGreaterThanOrEqual(idle.frame.minY, idleCell.frame.minY)
        XCTAssertLessThanOrEqual(idle.frame.maxY, idleCell.frame.maxY)
        let original = idle.value as? String
        idle.tap()
        XCTAssertNotEqual(idle.value as? String, original)
        app.terminate()
        app.launch()
        openSettings()
        for _ in 0..<8 where !idle.isHittable { app.swipeUp() }
        XCTAssertNotEqual(idle.value as? String, original)
        idle.tap()
        XCTAssertEqual(idle.value as? String, original)
        attach("settings088-native-switch-restored")
    }

    func test017SettingsAtAccessibilityTextSize() throws {
        app.terminate()
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-hasCompletedOnboarding", "YES", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        openSettings()
        XCTAssertTrue(app.cells["settings-user-customizations"].waitForExistence(timeout: 10))
        attach("settings088-accessibility-main-list")
        let certificates = app.cells["settings-signing-identities"]
        for _ in 0..<8 where !certificates.isHittable { app.swipeUp() }
        XCTAssertTrue(certificates.isHittable)
        certificates.tap()
        XCTAssertTrue(app.buttons["certificates-add"].waitForExistence(timeout: 10))
        app.buttons["signing-root-back"].tap()
        XCTAssertTrue(app.buttons["Einstellungen"].firstMatch.exists)
    }

    func test009OfflineSigningAndLocalizedAppActions() throws {
        app.terminate()
        app.launchArguments += ["-hasCompletedOnboarding", "YES"]
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        let myApps = app.buttons["Apps"].firstMatch
        XCTAssertTrue(myApps.waitForExistence(timeout: 20))
        myApps.tap()
        let add = app.buttons["my-apps-add"]
        let sign = app.buttons["my-apps-sign"]
        XCTAssertTrue(add.waitForExistence(timeout: 10))
        XCTAssertTrue(sign.exists)
        XCTAssertLessThan(add.frame.midX, app.frame.midX)
        XCTAssertGreaterThan(sign.frame.midX, app.frame.midX)
        attach("signing085-tabs-and-toolbar")
        add.tap()
        XCTAssertTrue(app.buttons["Aus Dateien wählen"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Über URL installieren"].exists)
        XCTAssertTrue(app.buttons["Aus IPA-Bibliothek wählen"].exists)
        XCTAssertFalse(app.buttons["Choose from Files"].exists)
        attach("signing085-german-add-menu")
        app.buttons["Über URL installieren"].tap()
        XCTAssertTrue(app.alerts.staticTexts["Gib die URL der zu installierenden IPA-Datei ein."].waitForExistence(timeout: 5))
        app.alerts.buttons["Abbrechen"].tap()
        sign.tap()
        let method = app.buttons["signing-method"]
        for _ in 0..<6 where !method.isHittable { app.swipeUp() }
        XCTAssertTrue(method.waitForExistence(timeout: 10))
        method.tap()
        XCTAssertTrue(app.buttons["Importiertes Zertifikat"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Apple-Account"].exists)
        app.buttons["Importiertes Zertifikat"].tap()
        let configure = app.buttons["signing-import-identity"]
        XCTAssertTrue(configure.waitForExistence(timeout: 5))
        attach("signing085-imported-without-account")
        configure.tap()
        XCTAssertTrue(app.buttons["Import Certificate and Private Key"].exists || app.buttons["Zertifikat und privaten Schlüssel importieren"].exists)
        XCTAssertTrue(app.buttons["Provisioning-Profile importieren"].exists)
        XCTAssertTrue(app.buttons["Speichern"].exists)
        XCTAssertFalse(app.buttons["Save"].exists)
        XCTAssertEqual(app.navigationBars.count, 1)
        attach("signing085-certificate-profile-editor")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["signing-root-back"].tap()
        XCTAssertTrue(sign.waitForExistence(timeout: 5))
        openSettings()
        let identities = app.cells["settings-signing-identities"]
        for _ in 0..<10 where !identities.isHittable { app.swipeUp() }
        XCTAssertTrue(identities.isHittable)
        identities.tap()
        app.buttons["certificates-signing-configuration"].tap()
        XCTAssertTrue(app.buttons["app-operations-signing-method"].waitForExistence(timeout: 10))
        app.buttons["app-operations-signing-method"].tap()
        app.buttons["Importiertes Zertifikat"].tap()
        XCTAssertTrue(app.buttons["app-operations-import-identity"].waitForExistence(timeout: 5))
        attach("signing085-imported-install-refresh")
        // Leave the simulator's persistent operation selection as it was.
        app.buttons["app-operations-signing-method"].tap()
        app.buttons["Apple-Account"].tap()
    }

    func test010SimpleCertificatesAndSigningRequest() throws {
        openCertificates()
        XCTAssertTrue(app.buttons["certificates-add"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.navigationBars.count, 1)
        // UIKit's menu wrapper also exposes an unnamed internal button.
        XCTAssertEqual(app.navigationBars.buttons.matching(NSPredicate(format: "label != ''")).count, 2)
        XCTAssertFalse(app.staticTexts["Aktives lokales Zertifikat"].exists)
        attach("certificates086-overview-light")
        app.buttons["certificates-add"].tap()
        for identifier in ["certificates-request", "certificates-create-apple", "certificates-import-file", "certificates-import-portal"] {
            XCTAssertTrue(app.buttons[identifier].waitForExistence(timeout: 5))
        }
        attach("certificates086-plus-menu")
        app.buttons["certificates-create-apple"].tap()
        XCTAssertTrue(app.navigationBars["Apple-Zertifikat erstellen"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["certificates-create-confirm"].isEnabled)
        app.buttons["Abbrechen"].tap()

        app.buttons["certificates-add"].tap()
        app.buttons["certificates-request"].tap()
        let requestName = "zLoader UI Request " + String(UUID().uuidString.prefix(8))
        let field = app.textFields["certificate-request-name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(requestName)
        attach("certificates086-request-form")
        app.buttons["certificate-request-create"].tap()
        let request = app.otherElements.matching(NSPredicate(format: "identifier BEGINSWITH %@", "certificate-request-row-"))
            .containing(.staticText, identifier: requestName).firstMatch
        XCTAssertTrue(request.waitForExistence(timeout: 20))
        attach("certificates086-saved-request")
        request.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "certificate-request-actions-")).firstMatch.tap()
        app.buttons["Anfrage löschen…"].tap()
        app.alerts.buttons["Abbrechen"].tap()
        XCTAssertTrue(request.exists)
        request.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "certificate-request-actions-")).firstMatch.tap()
        app.buttons["Anfrage löschen…"].tap()
        app.alerts.buttons["Löschen"].tap()
        XCTAssertFalse(request.waitForExistence(timeout: 2))

        app.buttons["certificates-add"].tap()
        app.buttons["certificates-import-portal"].tap()
        XCTAssertTrue(app.buttons["Fertig"].waitForExistence(timeout: 5))
        attach("certificates086-portal")
        app.buttons["Fertig"].tap()
        XCTAssertTrue(app.buttons["certificates-add"].waitForExistence(timeout: 5))
    }

    func test011CertificateImportAndDirectActivation() throws {
        openCertificates()
        app.buttons["certificates-add"].tap()
        app.buttons["certificates-import-file"].tap()
        let browse = app.buttons.matching(NSPredicate(format: "label IN %@", ["Browse", "Durchsuchen"])).firstMatch
        if browse.waitForExistence(timeout: 3) { browse.tap() }
        let local = app.staticTexts.matching(NSPredicate(format: "label IN %@", ["On My iPhone", "Auf meinem iPhone"])).firstMatch
        if local.waitForExistence(timeout: 3) { local.tap() }
        let folder = app.staticTexts["zLoader"].firstMatch
        if folder.waitForExistence(timeout: 3) { folder.tap() }
        let file = app.staticTexts.matching(NSPredicate(format: "label IN %@", ["Certificate-UI-086", "Certificate-UI-086.p12"])).firstMatch
        XCTAssertTrue(file.waitForExistence(timeout: 10), "Seed the generated certificate fixture into the simulator's Documents folder")
        file.tap()
        let open = app.buttons.matching(NSPredicate(format: "label IN %@", ["Open", "Öffnen"])).firstMatch
        if open.waitForExistence(timeout: 3) { open.tap() }
        let password = app.secureTextFields.firstMatch
        XCTAssertTrue(password.waitForExistence(timeout: 10))
        password.tap()
        password.typeText("ui-test-password")
        app.alerts.buttons.matching(NSPredicate(format: "label IN %@", ["Import", "Importieren"])).firstMatch.tap()
        XCTAssertTrue(app.alerts.buttons["OK"].waitForExistence(timeout: 10))
        app.alerts.buttons["OK"].tap()
        let row = app.otherElements.matching(NSPredicate(format: "identifier BEGINSWITH %@", "certificate-row-"))
            .containing(.staticText, identifier: "zLoader UI Certificate").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        let use = row.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "certificate-use-")).firstMatch
        XCTAssertTrue(use.exists)
        let useID = use.identifier
        let previousActive = app.buttons.matching(NSPredicate(format: "label == %@", "Zertifikat deaktivieren")).firstMatch
        let previousUseID = previousActive.exists ? previousActive.identifier : nil
        use.tap()
        XCTAssertEqual(app.buttons[useID].label, "Zertifikat deaktivieren")
        XCTAssertFalse(app.alerts.firstMatch.exists)
        attach("certificates086-active-light")

        // Restart to verify persisted certificate selection and the dark palette.
        openCertificates(appearance: "dark")
        XCTAssertTrue(app.buttons[useID].waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons[useID].label, "Zertifikat deaktivieren")
        attach("certificates086-active-dark")
        app.buttons[useID].tap()
        XCTAssertEqual(app.buttons[useID].label, "Zertifikat verwenden")
        XCTAssertFalse(app.alerts.firstMatch.exists)
        let actions = row.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "certificate-actions-")).firstMatch
        actions.tap()
        app.buttons["Details"].tap()
        XCTAssertTrue(app.navigationBars["Zertifikatsdetails"].waitForExistence(timeout: 5) || app.navigationBars["Certificate Details"].exists)
        XCTAssertEqual(app.navigationBars.count, 1)
        app.navigationBars.buttons.firstMatch.tap()
        actions.tap()
        app.buttons["Nur lokal löschen…"].tap()
        app.alerts.buttons.matching(NSPredicate(format: "label IN %@", ["Delete", "Löschen"])).firstMatch.tap()
        if app.alerts.buttons["OK"].waitForExistence(timeout: 5) { app.alerts.buttons["OK"].tap() }
        XCTAssertFalse(row.exists)
        if let previousUseID, app.buttons[previousUseID].exists { app.buttons[previousUseID].tap() }
    }

    private func openCertificates(appearance: String = "light") {
        app.terminate()
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-hasCompletedOnboarding", "YES", "-zLoader.appearance", appearance]
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        let settings = app.buttons["Einstellungen"].firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 20))
        settings.tap()
        let certificates = app.cells["settings-signing-identities"]
        for _ in 0..<10 where !certificates.isHittable { app.swipeUp() }
        XCTAssertTrue(certificates.isHittable)
        certificates.tap()
        XCTAssertTrue(app.buttons["certificates-add"].waitForExistence(timeout: 10))
    }

    @discardableResult private func selectIdentity(virtual: Bool) -> String {
        openSettings()
        let container = app.staticTexts["Container-Einstellungen"].firstMatch
        for _ in 0..<8 where !container.isHittable { app.swipeUp() }
        container.tap()
        app.buttons["container-device-identity-settings"].tap()
        app.buttons["container-device-identity-mode"].tap()
        let choice = virtual ? "Virtuelle Geräteidentität verwenden" : "Host-Gerät verwenden"
        let button = app.buttons[choice].firstMatch
        if button.exists { button.tap() } else { app.staticTexts[choice].firstMatch.tap() }
        let idfv = app.staticTexts["container-shared-idfv"]
        XCTAssertTrue(idfv.waitForExistence(timeout: 5))
        return idfv.label
    }

    private func launchContainer(_ name: String) {
        app.tabBars.buttons["Apps"].tap()
        let pages = app.segmentedControls["my-apps-pages"]
        XCTAssertTrue(pages.waitForExistence(timeout: 15))
        pages.buttons["App-Container"].tap()
        let run = app.buttons["container-app-run-de.zloader.acceptance." + name]
        XCTAssertTrue(run.waitForExistence(timeout: 10))
        run.tap()
        XCTAssertTrue(app.staticTexts["fixture-title"].waitForExistence(timeout: 20))
    }

    func test024LibraryAndUnsignedInstallPicker() throws {
        app.terminate()
        app.launchEnvironment["ZLOADER_LIBRARY_FIXTURES"] = "1"
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-hasCompletedOnboarding", "YES", "-zLoader.showTabLabels", "YES"]
        app.launch()
        let home = app.buttons["main-tab-0"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 15))
        home.tap()
        let library = app.buttons["discover-ipa-library"]
        XCTAssertTrue(library.waitForExistence(timeout: 15))
        XCTAssertEqual(library.label, "Bibliothek")
        openLibrary()
        XCTAssertTrue(app.buttons["library-import"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["library-sign"].exists)
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "library-item-"))
        expectation(for: NSPredicate(format: "count == 3"), evaluatedWith: rows)
        waitForExpectations(timeout: 15)
        XCTAssertTrue(rows.element(boundBy: 0).label.contains("Signed Fixture"))
        app.buttons["library-import"].tap()
        let cancelImport = app.buttons.matching(NSPredicate(format: "label IN %@", ["Abbrechen", "Cancel"])).firstMatch
        XCTAssertTrue(cancelImport.waitForExistence(timeout: 10))
        attach("library0813-import-without-installing")
        cancelImport.tap()
        XCTAssertTrue(app.buttons["library-sign"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.alerts.firstMatch.exists)
        XCTAssertFalse(app.buttons["In Dateien sichern"].exists)
        attach("library0813-default-newest")
        rows.element(boundBy: 0).press(forDuration: 1.2)
        let install = app.buttons["Installieren"]
        let other = app.buttons["Auf anderem Gerät installieren"]
        XCTAssertTrue(install.waitForExistence(timeout: 5))
        XCTAssertTrue(other.exists)
        XCTAssertLessThan(install.frame.minY, other.frame.minY)
        other.tap()
        XCTAssertTrue(app.staticTexts["Signed Fixture"].waitForExistence(timeout: 10))
        attach("library0813-other-device-server")
        app.buttons["Fertig"].tap()
        rows.element(boundBy: 0).press(forDuration: 1.2)
        app.buttons["Installieren"].tap()
        XCTAssertTrue(app.staticTexts["Die IPA bleibt auf diesem Gerät. Zum Starten der Installation wird eine Internetverbindung benötigt."].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["library-install-trust-profile"].exists)
        attach("library0813-system-install-no-manual-profile")
        app.buttons["Fertig"].tap()
        app.buttons["library-sort-filter"].tap()
        app.buttons["Unsigniert"].tap()
        expectation(for: NSPredicate(format: "count == 2"), evaluatedWith: rows)
        waitForExpectations(timeout: 5)
        XCTAssertFalse(rows.allElementsBoundByIndex.contains { $0.label.contains("Signed Fixture") })
        app.buttons["library-sort-filter"].tap()
        app.buttons["Hinzugefügt (älteste zuerst)"].tap()
        XCTAssertTrue(rows.element(boundBy: 0).label.contains("Older Download"))
        attach("library0813-filter-oldest")
        app.buttons["library-sign"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["signing-method"].waitForExistence(timeout: 10))
        app.buttons["signing-choose-ipa"].tap()
        app.buttons["Aus Bibliothek wählen"].tap()
        let inputs = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "signing-library-item-"))
        expectation(for: NSPredicate(format: "count == 2"), evaluatedWith: inputs)
        waitForExpectations(timeout: 10)
        XCTAssertFalse(inputs.allElementsBoundByIndex.contains { $0.label.contains("Signed Fixture") })
        inputs.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["signing-choose-ipa"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["signing-choose-ipa"].label.contains("Download"))
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["signing-root-back"].tap()
        app.buttons["main-tab-2"].firstMatch.tap()
        XCTAssertFalse(app.buttons["my-apps-sign"].exists)
        app.buttons["my-apps-add"].tap()
        app.buttons["Aus Bibliothek wählen"].tap()
        expectation(for: NSPredicate(format: "count == 2"), evaluatedWith: rows)
        waitForExpectations(timeout: 10)
        XCTAssertFalse(rows.allElementsBoundByIndex.contains { $0.label.contains("Signed Fixture") })
        rows.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["install-destination-device"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["install-destination-container"].exists)
        attach("library0813-install-destination")
        app.buttons["Abbrechen"].tap()
        app.launchEnvironment.removeValue(forKey: "ZLOADER_LIBRARY_FIXTURES")
    }

    func test025AdaptiveLibraryAndInstallation() throws {
        for category in ["UICTContentSizeCategoryXS", "UICTContentSizeCategoryXXXL", "UICTContentSizeCategoryAccessibilityXXXL"] {
            app.terminate()
            app.launchEnvironment["ZLOADER_LIBRARY_FIXTURES"] = "1"
            app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-hasCompletedOnboarding", "YES", "-UIPreferredContentSizeCategoryName", category, "-zLoader.showTabLabels", "YES"]
            app.launch()
            let home = app.buttons["main-tab-0"].firstMatch
            XCTAssertTrue(home.waitForExistence(timeout: 15)); home.tap()
            openLibrary()
            XCTAssertTrue(app.buttons["library-import"].waitForExistence(timeout: 10))
            XCTAssertTrue(app.buttons["library-import"].isHittable)
            XCTAssertTrue(app.buttons["library-sign"].isHittable)
            XCTAssertTrue(app.buttons["library-sort-filter"].isHittable)
            attach("adaptive0813-library-" + category)
            app.buttons["signing-root-back"].tap()
            openSettings()
            for _ in 0..<8 where !app.cells["settings-appearance"].isHittable { app.swipeUp() }
            XCTAssertTrue(app.cells["settings-appearance"].isHittable)
            attach("adaptive0813-settings-" + category)
            app.terminate()
            app.launchEnvironment["ZLOADER_UI_PREVIEW"] = "installation"
            app.launch()
            let container = app.buttons["install-destination-container"]
            XCTAssertTrue(app.buttons["install-destination-device"].waitForExistence(timeout: 10))
            for _ in 0..<10 where !container.exists || !container.isHittable { app.swipeUp() }
            XCTAssertTrue(container.waitForExistence(timeout: 5))
            XCTAssertTrue(container.isHittable)
            attach("adaptive0813-installation-" + category)
            container.tap()
            XCTAssertTrue(app.staticTexts["Container"].waitForExistence(timeout: 5))
            app.launchEnvironment.removeValue(forKey: "ZLOADER_UI_PREVIEW")
        }
        app.launchEnvironment.removeValue(forKey: "ZLOADER_LIBRARY_FIXTURES")
    }

    func test026AdaptiveLegacyAlertContent() throws {
        app.terminate()
        app.launchEnvironment["ZLOADER_UI_PREVIEW"] = "alert"
        app.launchArguments = ["-AppleLanguages", "(de)", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        let last = app.buttons["alert-choice-2"]
        XCTAssertTrue(last.waitForExistence(timeout: 10))
        for _ in 0..<10 where !last.isHittable { app.swipeUp() }
        XCTAssertTrue(last.isHittable)
        attach("adaptive0813-legacy-alert")
        last.tap()
        XCTAssertTrue(app.staticTexts["AlertSelection"].waitForExistence(timeout: 5))
        app.launchEnvironment.removeValue(forKey: "ZLOADER_UI_PREVIEW")
    }

    func test027LibraryNavigationAcrossTabs() throws {
        app.terminate()
        app.launchEnvironment["ZLOADER_LIBRARY_FIXTURES"] = "1"
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-hasCompletedOnboarding", "YES", "-zLoader.showTabLabels", "YES"]
        app.launch()
        let home = app.buttons["main-tab-0"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 15)); home.tap()
        openLibrary()
        openSettings()
        home.tap()
        XCTAssertTrue(app.buttons["signing-root-back"].waitForExistence(timeout: 5))
        app.buttons["signing-root-back"].tap()
        XCTAssertTrue(app.buttons["discover-ipa-library"].waitForExistence(timeout: 5))
        app.buttons["main-tab-2"].firstMatch.tap()
        app.buttons["my-apps-add"].tap()
        app.buttons["Aus Bibliothek wählen"].tap()
        XCTAssertTrue(app.buttons["signing-root-back"].waitForExistence(timeout: 5))
        openSettings()
        app.buttons["main-tab-2"].firstMatch.tap()
        app.buttons["signing-root-back"].tap()
        XCTAssertTrue(app.buttons["my-apps-add"].waitForExistence(timeout: 5))
        attach("library0813-restored-native-navigation")
        app.terminate()
        app.launchEnvironment["ZLOADER_UI_PREVIEW"] = "splash"
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["splash-screen"].firstMatch.waitForExistence(timeout: 10))
        attach("adaptive0813-splash")
        app.launchEnvironment.removeValue(forKey: "ZLOADER_UI_PREVIEW")
        app.launchEnvironment.removeValue(forKey: "ZLOADER_LIBRARY_FIXTURES")
    }

    private func openLibrary() {
        let direct = app.buttons["discover-ipa-library"].firstMatch
        if !direct.exists || !direct.isHittable {
            let overflow = app.buttons["OverflowBarButtonItem"].firstMatch
            XCTAssertTrue(overflow.waitForExistence(timeout: 5))
            overflow.tap()
        }
        let action = direct.exists && direct.isHittable ? direct : app.buttons["Bibliothek"].firstMatch
        XCTAssertTrue(action.waitForExistence(timeout: 5))
        action.tap()
    }

    private func openSettings() {
        let settings = app.buttons["main-tab-3"].firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 15))
        for index in 0..<4 { XCTAssertTrue(app.buttons["main-tab-\(index)"].firstMatch.exists) }
        XCTAssertFalse(app.buttons["main-tab-4"].exists)
        settings.tap()
        for _ in 0..<6 where !app.cells["settings-appearance"].exists {
            let back = app.navigationBars.buttons.firstMatch
            if back.exists { back.tap() }
        }
        XCTAssertTrue(app.cells["settings-appearance"].waitForExistence(timeout: 10))
    }

    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
