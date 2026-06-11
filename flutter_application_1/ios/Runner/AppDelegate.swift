import Flutter
import UIKit
import BrazeKit
import braze_plugin

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {

        BrazePlugin.configure { configuration in
            configuration.api.key = "5d493ffc-d617-453d-816d-e40ccf2af227"
            configuration.api.endpoint = "sdk.fra-02.braze.eu"
        }

        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
        GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    }
}
