import XCTest
import WebKit
@testable import FruitySaga
@MainActor final class WebGameTests: XCTestCase {
    func testBundledGameBootsOfflineAndIncludedToolsWork() async throws {
        let controller=GameViewController();controller.loadViewIfNeeded()
        let window=UIWindow(frame:CGRect(x:0,y:0,width:393,height:852));window.rootViewController=controller;window.makeKeyAndVisible()
        defer { window.isHidden=true }
        var loaded=false
        for _ in 0..<300 {
            if let ready=try? await controller.webView.evaluateJavaScript("typeof sugarRush !== 'undefined' && typeof openOrchard === 'function'"),ready as? Bool == true { loaded=true;break }
            try await Task.sleep(nanoseconds:100_000_000)
        }
        XCTAssertTrue(loaded,"Bundled game must initialize without network access")
        guard loaded else { return }
        let pass=try await controller.webView.evaluateJavaScript("""
        (()=>{modal.close();P.setProfile(saved,'Native Test',1);launch(1);
        const before=P.wallet(saved).coins;for(let i=0;i<20;i++){FruitPowerShop.refill(saved,'seed');FruitPowerShop.consume(saved,'seed');}
        const unlimited=FruitHints.claimFree(saved,1)&&FruitHints.claimFree(saved,1)&&S.ensure(saved).hearts.value===10;
        store();return unlimited&&before===P.wallet(saved).coins&&C.LEVELS.length===2000&&typeof FruitMemory==='undefined'&&!document.querySelector('#ad-footer')&&document.querySelectorAll('#board .cell').length>0;})()
        """)
        XCTAssertEqual(pass as? Bool,true)
        let audio=try await controller.webView.evaluateJavaScript("Object.keys(FruitEmbeddedVoices).length > 0 && Object.values(FruitEmbeddedVoices).every(v=>v.startsWith('data:audio/wav;base64,'))")
        XCTAssertEqual(audio as? Bool,true)
        _=try await controller.webView.evaluateJavaScript("openOrchard();document.querySelector('#orchard-page').hidden")
        let broken=try await controller.webView.evaluateJavaScript("Array.from(document.images).filter(i=>i.complete&&!i.naturalWidth).map(i=>i.getAttribute('src'))")
        XCTAssertEqual((broken as? [String]) ?? ["unknown"],[])
    }
}
