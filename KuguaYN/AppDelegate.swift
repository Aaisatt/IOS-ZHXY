import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let login = LoginViewController()
        let nav = UINavigationController(rootViewController: login)
        nav.setNavigationBarHidden(true, animated: false)
        nav.view.backgroundColor = UIColor(hex: 0xEAF8EF)

        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = nav
        window.backgroundColor = UIColor(hex: 0xEAF8EF)
        window.makeKeyAndVisible()
        self.window = window
        return true
    }
}
