import XCTest
@testable import FruitySaga
final class SaveStoreTests: XCTestCase {
    func testSaveSurvivesNewStoreAndRejectsUnknownOrInvalidPayloads() {
        let suite="fruity-tests-"+UUID().uuidString
        let defaults=UserDefaults(suiteName:suite)!
        defer { defaults.removePersistentDomain(forName:suite) }
        let s=SaveStore(defaults:defaults),key="sugar-rush-odyssey-v2"
        XCTAssertTrue(s.save(key:key,value:"{\"current\":12,\"completed\":{}}"))
        XCTAssertEqual(SaveStore(defaults:defaults).snapshot[key],"{\"current\":12,\"completed\":{}}")
        XCTAssertFalse(s.save(key:"token",value:"{}"))
        XCTAssertFalse(s.save(key:key,value:"broken JSON"))
        XCTAssertFalse(s.save(key:key,value:String(repeating:"x",count:2_000_001)))
        XCTAssertTrue(s.save(key:key,value:nil));XCTAssertNil(s.snapshot[key])
    }
    func testNavigationCannotEscapeBundledHTML() {
        let root=URL(fileURLWithPath:"/Bundle/Web",isDirectory:true)
        XCTAssertTrue(GamePolicy.bundled(root.appendingPathComponent("index.html"),root:root))
        for text in ["https://example.com/index.html","file:///Bundle/Web/../private/index.html","file:///Bundle/Web/engine.js","file:///Bundle/Web-other/index.html"] {
            XCTAssertFalse(GamePolicy.bundled(URL(string:text)!,root:root))
        }
    }
}
