import AppKit

@MainActor
final class MenuController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()
    private let audio: AudioController
    private var settings = AppSettings()
    private let loginItems = LoginItemController()
    private var soundItems: [Sound: NSMenuItem] = [:]
    private let playItem = NSMenuItem()
    private let pauseItem = NSMenuItem()
    private let stopItem = NSMenuItem()
    private let loginItem = NSMenuItem()

    override init() {
        audio = AudioController(sound: settings.sound)
        super.init()
        configureStatusItem()
        buildMenu()
        audio.onStateChange = { [weak self] _ in self?.refresh() }
        refresh()
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else { return }
        button.image = NSImage(
            systemSymbolName: "waveform",
            accessibilityDescription: "Soundscape"
        )
        button.toolTip = "Soundscape"
        statusItem.menu = menu
    }

    private func buildMenu() {
        let heading = NSMenuItem(title: "Soundscape", action: nil, keyEquivalent: "")
        heading.isEnabled = false
        menu.addItem(heading)
        menu.addItem(.separator())

        let soundMenu = NSMenu()
        for sound in Sound.allCases {
            let item = item(sound.title, #selector(selectSound(_:)))
            item.representedObject = sound.rawValue
            soundMenu.addItem(item)
            soundItems[sound] = item
        }
        let sounds = NSMenuItem(title: "Sound", action: nil, keyEquivalent: "")
        sounds.submenu = soundMenu
        menu.addItem(sounds)

        menu.addItem(.separator())

        configure(playItem, title: "Play", action: #selector(play), key: "p")
        configure(pauseItem, title: "Pause", action: #selector(pause), key: "p")
        pauseItem.keyEquivalentModifierMask = [.command, .shift]
        configure(stopItem, title: "Stop", action: #selector(stop), key: ".")
        menu.addItem(playItem)
        menu.addItem(pauseItem)
        menu.addItem(stopItem)
        menu.addItem(.separator())

        configure(loginItem, title: "Start at Login", action: #selector(toggleLogin), key: "")
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(item("Quit Soundscape", #selector(NSApplication.terminate(_:)), key: "q"))
    }

    @objc private func play() {
        do { try audio.play() } catch { show(error) }
    }

    @objc private func pause() { audio.pause() }
    @objc private func stop() { audio.stop() }

    @objc private func selectSound(_ sender: NSMenuItem) {
        guard let rawValue = sender.representedObject as? String,
              let sound = Sound(rawValue: rawValue) else { return }
        do {
            try audio.select(sound)
            settings.sound = sound
            refresh()
        } catch { show(error) }
    }

    @objc private func toggleLogin() {
        do {
            try loginItems.setEnabled(!loginItems.isEnabled)
            refresh()
        } catch { show(error) }
    }

    private func refresh() {
        soundItems.forEach { $0.value.state = $0.key == audio.sound ? .on : .off }
        playItem.isEnabled = audio.state != .playing
        pauseItem.isEnabled = audio.state == .playing
        stopItem.isEnabled = audio.state != .stopped
        loginItem.state = loginItems.isEnabled ? .on : .off
        statusItem.button?.image = NSImage(
            systemSymbolName: audio.state == .playing ? "waveform.circle.fill" : "waveform",
            accessibilityDescription: audio.state == .playing ? "Soundscape playing" : "Soundscape stopped"
        )
    }

    private func show(_ error: Error) {
        let alert = NSAlert(error: error)
        alert.alertStyle = .warning
        alert.runModal()
    }

    private func item(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        NSMenuItem(title: title, action: action, keyEquivalent: key).withTarget(self)
    }

    private func configure(_ item: NSMenuItem, title: String, action: Selector, key: String) {
        item.title = title
        item.action = action
        item.target = self
        item.keyEquivalent = key
    }
}

private extension NSMenuItem {
    func withTarget(_ target: AnyObject) -> NSMenuItem {
        self.target = target
        return self
    }
}
