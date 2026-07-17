import AppKit

@MainActor
final class MenuController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()
    private let audio: AudioController
    private var settings = AppSettings()
    private let loginItems = LoginItemController()
    private let sleepTimer = SleepTimer()
    private var soundItems: [Sound: NSMenuItem] = [:]
    private var sleepItems: [SleepDuration: NSMenuItem] = [:]
    private let sleepOffItem = NSMenuItem()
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
        sleepTimer.onExpire = { [weak self] in
            self?.audio.stop()
            self?.refresh()
        }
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
        menu.addItem(sleepTimerItem())
        menu.addItem(.separator())

        configure(loginItem, title: "Start at Login", action: #selector(toggleLogin), key: "")
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(item("Quit Soundscape", #selector(NSApplication.terminate(_:)), key: "q"))
    }

    private func sleepTimerItem() -> NSMenuItem {
        let submenu = NSMenu()
        configure(sleepOffItem, title: "Off", action: #selector(cancelSleepTimer), key: "")
        submenu.addItem(sleepOffItem)
        submenu.addItem(.separator())
        for duration in SleepDuration.allCases {
            let item = item(duration.title, #selector(setSleepTimer(_:)))
            item.representedObject = duration.rawValue
            submenu.addItem(item)
            sleepItems[duration] = item
        }
        let parent = NSMenuItem(title: "Sleep Timer", action: nil, keyEquivalent: "")
        parent.submenu = submenu
        return parent
    }

    @objc private func play() {
        do { try audio.play() } catch { show(error) }
    }

    @objc private func pause() { audio.pause() }

    @objc private func stop() {
        sleepTimer.cancel()
        audio.stop()
    }

    @objc private func setSleepTimer(_ sender: NSMenuItem) {
        guard audio.state != .stopped,
              let minutes = sender.representedObject as? Int,
              let duration = SleepDuration(rawValue: minutes) else { return }
        sleepTimer.start(duration)
        refresh()
    }

    @objc private func cancelSleepTimer() {
        sleepTimer.cancel()
        refresh()
    }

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
        sleepOffItem.state = sleepTimer.duration == nil ? .on : .off
        sleepOffItem.isEnabled = sleepTimer.duration != nil
        sleepItems.forEach {
            $0.value.state = $0.key == sleepTimer.duration ? .on : .off
            $0.value.isEnabled = audio.state != .stopped
        }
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
