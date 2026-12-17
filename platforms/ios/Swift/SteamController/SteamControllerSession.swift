// SteamControllerSession.swift — Steam Controller for the life of the process
// SPDX-License-Identifier: GPL-3.0+

import Foundation
import GameController
import CoreGraphics
@preconcurrency import SteamControllerKit

/// Connected flag, pause-menu requests, and whether the pause menu owns the pad.
@MainActor
@Observable
final class SteamControllerStatus {
    static let shared = SteamControllerStatus()

    private(set) var isConnected = false
    /// True while the in-game pause menu is on screen. The library is a menu too,
    /// but that follows "the VM is not running" inside the session.
    var menuOwnsInput = false {
        didSet {
            if menuOwnsInput != oldValue {
                SteamControllerSession.reapply()
            }
        }
    }
    private(set) var pauseRequest: UInt64 = 0

    func setConnected(_ connected: Bool) {
        isConnected = connected
    }

    func requestPause() {
        pauseRequest &+= 1
    }

    private init() {}
}

/// Owns the Bluetooth driver from launch until the process ends.
///
/// Samples for player 1 go straight into the DualShock 2 pad setters. A hidden
/// virtual gamepad named Steam Controller is what controller lists and the
/// menu see. During a game that virtual pad stays at rest, so the D-pad is not
/// folded into the left stick. `publishExtendedGamepad` stays off for the same
/// reason: the kit's publisher mixes the D-pad into the stick.
@objc(SteamControllerSession)
public final class SteamControllerSession: NSObject, SteamGamepadBridge {
    @objc public static func start() {
        shared.startIfNeeded()
    }

    static func reapply() {
        shared.refreshVirtual()
    }

    // The driver lives for the process and is touched from the main queue.
    private nonisolated(unsafe) static let shared = SteamControllerSession()

    private let center = SteamControllerCenter()
    private let pad = SteamVirtualPad()
    private var latest = SteamGamepadState.idle
    private var started = false
    private var playerConnected = false

    public override init() {
        super.init()
    }

    private func startIfNeeded() {
        guard !started else { return }
        started = true
        SteamControllerNaming.install()
        center.publishExtendedGamepad = false
        center.addBridge(self)
        center.onControllersChange = { [weak self] list in
            self?.noteControllers(list)
        }
        center.start()
        print("[ARMSX2 iOS] Steam Controller driver started")
    }

    public func setButton(_ button: SteamGamepadButton, pressed: Bool, slot: Int) {
        guard slot == 0 else { return }
        if pressed {
            latest.pressed.insert(button)
        } else {
            latest.pressed.remove(button)
        }
        if button == .guide, pressed, ARMSX2Bridge.isVMRunning() {
            onMain { SteamControllerStatus.shared.requestPause() }
        }
        if let padButton = SteamPadMapping.padButton(for: button) {
            ARMSX2Bridge.applySteamControllerButton(padButton, pressed: pressed)
        }
        refreshVirtual()
    }

    public func setLeftStick(x: Float, y: Float, slot: Int) {
        guard slot == 0 else { return }
        latest.leftStick = SteamStick(x: x, y: y)
        let shaped = shape(x: x, y: y, left: true)
        ARMSX2Bridge.applySteamControllerLeftStickX(shaped.x, y: shaped.y)
        refreshVirtual()
    }

    public func setRightStick(x: Float, y: Float, slot: Int) {
        guard slot == 0 else { return }
        latest.rightStick = SteamStick(x: x, y: y)
        let shaped = shape(x: x, y: y, left: false)
        ARMSX2Bridge.applySteamControllerRightStickX(shaped.x, y: shaped.y)
        refreshVirtual()
    }

    public func setTriggers(left: Float, right: Float, slot: Int) {
        guard slot == 0 else { return }
        latest.leftTrigger = left
        latest.rightTrigger = right
        ARMSX2Bridge.applySteamControllerLeftTrigger(
            SteamPadMapping.gameTrigger(left),
            rightTrigger: SteamPadMapping.gameTrigger(right))
        refreshVirtual()
    }

    fileprivate func refreshVirtual() {
        // No virtual pad until a real Steam Controller is connected, or the
        // picker would list one while the phone is on its own.
        guard playerConnected else { return }
        pad.show(menu: menuMode(), state: latest)
    }

    private func noteControllers(_ list: [SteamController]) {
        let connected = list.contains { $0.sdlSlot == 0 }
        let wasConnected = playerConnected
        playerConnected = connected
        onMain { SteamControllerStatus.shared.setConnected(connected) }
        if connected {
            if !wasConnected {
                print("[ARMSX2 iOS] Steam Controller connected")
            }
            refreshVirtual()
        } else if wasConnected {
            latest = .idle
            pad.shutdown()
            print("[ARMSX2 iOS] Steam Controller disconnected")
        }
    }

    private func menuMode() -> Bool {
        onMain { SteamControllerStatus.shared.menuOwnsInput || !ARMSX2Bridge.isVMRunning() }
    }

    private func shape(x: Float, y: Float, left: Bool) -> (x: Float, y: Float) {
        let bridge = SteamPadMapping.bridgeAxes(x: x, y: y)
        return onMain {
            let controller = SettingsStore.shared.controller
            let inversion = controller.stickInversion(for: left ? .left : .right)
            let adjust = SteamPadMapping.StickAdjust(
                deadZone: controller.gameControllerDeadZone,
                instant: left
                    ? controller.gameControllerLeftInstantDeadzoneEnabled
                    : controller.gameControllerRightInstantDeadzoneEnabled,
                negativeDeadzone: left
                    ? controller.gameControllerLeftNegativeDeadzone
                    : controller.gameControllerRightNegativeDeadzone,
                invertX: inversion.x,
                invertY: inversion.y)
            return SteamPadMapping.adjustStick(x: bridge.x, y: bridge.y, adjust: adjust)
        }
    }

    private func onMain<T: Sendable>(_ body: @MainActor () -> T) -> T {
        if Thread.isMainThread {
            return MainActor.assumeIsolated(body)
        }
        return DispatchQueue.main.sync {
            MainActor.assumeIsolated(body)
        }
    }
}

/// Hidden virtual gamepad so the Steam Controller shows up by name.
///
/// Apple's virtual pad accepts face buttons, shoulders, triggers, and both
/// sticks. D-pad, Menu, stick clicks, and the Steam button are not elements.
/// Those go through the DualShock 2 setters. Axes are -1...1, with 0 at rest.
private final class SteamVirtualPad {
    private var virtual: GCVirtualController?
    private var controller: GCController?
    private var connecting = false
    private var pending = SteamGamepadState.idle
    private var showingMenu = false
    private var presentedNeutral = false

    private static let elements: [String] = [
        GCInputButtonA, GCInputButtonB, GCInputButtonX, GCInputButtonY,
        GCInputLeftShoulder, GCInputRightShoulder,
        GCInputLeftTrigger, GCInputRightTrigger,
        GCInputLeftThumbstick, GCInputRightThumbstick,
    ]

    func show(menu: Bool, state: SteamGamepadState) {
        if !menu, presentedNeutral, virtual != nil, !connecting {
            return
        }
        showingMenu = menu
        pending = menu ? state : .idle
        if virtual == nil, !connecting {
            connect()
            return
        }
        push()
    }

    func shutdown() {
        let created = virtual
        if let controller {
            SteamControllerNaming.release(controller)
        }
        pending = .idle
        showingMenu = false
        presentedNeutral = false
        connecting = false
        virtual = nil
        controller = nil
        created?.disconnect()
    }

    private func connect() {
        let configuration = GCVirtualController.Configuration()
        configuration.elements = Set(Self.elements)
        let created = GCVirtualController(configuration: configuration)
        virtual = created
        connecting = true
        presentedNeutral = false
        SteamControllerNaming.beginClaim()
        hide(created)
        created.connect { [weak self] error in
            let finish = {
                let named = created.controller
                if let named {
                    SteamControllerNaming.claim(named)
                } else {
                    SteamControllerNaming.endClaim()
                }
                guard let self, self.virtual === created else {
                    if let named {
                        SteamControllerNaming.release(named)
                    }
                    created.disconnect()
                    return
                }
                self.connecting = false
                if error != nil {
                    print("[ARMSX2 iOS] Steam virtual gamepad failed: \(String(describing: error))")
                    self.virtual = nil
                    self.controller = nil
                    if let named {
                        SteamControllerNaming.release(named)
                    }
                    created.disconnect()
                    return
                }
                self.hide(created)
                self.controller = named
                named?.playerIndex = .index1
                self.push()
            }
            if Thread.isMainThread {
                finish()
            } else {
                DispatchQueue.main.async(execute: finish)
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) {
            SteamControllerNaming.endClaim()
        }
    }

    private func hide(_ virtual: GCVirtualController) {
        for name in Self.elements {
            virtual.updateConfiguration(forElement: name) { element in
                element.isHidden = true
                return element
            }
        }
    }

    private func push() {
        guard let virtual, !connecting else { return }
        let state = showingMenu ? pending : .idle
        func hold(_ down: Bool, _ name: String) {
            virtual.setValue(down ? 1 : 0, forButtonElement: name)
        }
        hold(state.isPressed(.south), GCInputButtonA)
        hold(state.isPressed(.east), GCInputButtonB)
        hold(state.isPressed(.west), GCInputButtonX)
        hold(state.isPressed(.north), GCInputButtonY)
        hold(state.isPressed(.leftBumper), GCInputLeftShoulder)
        hold(state.isPressed(.rightBumper), GCInputRightShoulder)
        virtual.setValue(CGFloat(SteamPadMapping.clampTrigger(state.leftTrigger)), forButtonElement: GCInputLeftTrigger)
        virtual.setValue(CGFloat(SteamPadMapping.clampTrigger(state.rightTrigger)), forButtonElement: GCInputRightTrigger)
        let deadZone: Float = 0.2
        let left = showingMenu
            ? SteamPadMapping.menuLeftStick(from: state, deadZone: deadZone)
            : (x: Float(0), y: Float(0))
        let right = showingMenu
            ? SteamPadMapping.menuRightStick(from: state, deadZone: deadZone)
            : (x: Float(0), y: Float(0))
        virtual.setPosition(CGPoint(x: CGFloat(left.x), y: CGFloat(left.y)),
                            forDirectionPadElement: GCInputLeftThumbstick)
        virtual.setPosition(CGPoint(x: CGFloat(right.x), y: CGFloat(right.y)),
                            forDirectionPadElement: GCInputRightThumbstick)
        presentedNeutral = !showingMenu
    }
}
