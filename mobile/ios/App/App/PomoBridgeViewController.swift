import UIKit
import Capacitor

class PomoBridgeViewController: CAPBridgeViewController {
    override open func capacitorDidLoad() {
        bridge?.registerPluginInstance(AppIconPlugin())
        bridge?.registerPluginInstance(NativeGlassPlugin())
    }
}
