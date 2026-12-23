import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  static var hiddenInSwitcher = false

  private var cover: UIView?

  // iOS takes the picture of the app switcher once the scene is inactive.
  override func sceneWillResignActive(_ scene: UIScene) {
    super.sceneWillResignActive(scene)
    guard Self.hiddenInSwitcher, cover == nil, let window else { return }
    let cover = UIView(frame: window.bounds)
    cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    cover.backgroundColor = .systemBackground
    window.addSubview(cover)
    self.cover = cover
  }

  override func sceneDidBecomeActive(_ scene: UIScene) {
    super.sceneDidBecomeActive(scene)
    cover?.removeFromSuperview()
    cover = nil
  }
}
