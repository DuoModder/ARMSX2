// SteamPadMapping.swift — 2026 Steam Controller to DualShock 2
// SPDX-License-Identifier: GPL-3.0+

import Foundation
import SteamControllerKit

/// How one Steam Controller sample becomes player 1's DualShock 2.
///
/// Face buttons follow Xbox positions: A is the bottom button. The kit's stick
/// Y is up. The pad bridge uses SDL's sign, so positive Y is down.
enum SteamPadMapping {
    static let displayName = "Steam Controller"
    /// Matches the SDL gameplay path, which ignores a trigger at or under this.
    static let triggerFloor: Float = 0.1

    struct StickAdjust: Equatable {
        var deadZone: Float
        var instant: Bool
        var negativeDeadzone: Float
        var invertX: Bool
        var invertY: Bool
    }

    /// DualShock 2 button for a Steam button. The Steam button and the quick-access
    /// button are not pad buttons. The Steam button opens the pause menu.
    static func padButton(for button: SteamGamepadButton) -> ARMSX2PadButton? {
        switch button {
        case .south: .cross
        case .east: .circle
        case .west: .square
        case .north: .triangle
        case .leftBumper: .l1
        case .rightBumper: .r1
        case .leftStick: .l3
        case .rightStick: .r3
        case .menu: .start
        case .view: .select
        case .dpadUp: .up
        case .dpadDown: .down
        case .dpadLeft: .left
        case .dpadRight: .right
        case .guide, .quickAccess: nil
        }
    }

    /// Bridge space. Positive Y is down.
    static func bridgeAxes(x: Float, y: Float) -> (x: Float, y: Float) {
        (clampStick(x), clampStick(-y))
    }

    /// Deadzone and invert, in bridge space, matching the SDL stick path.
    static func adjustStick(x: Float, y: Float, adjust: StickAdjust) -> (x: Float, y: Float) {
        var x = abs(x) > adjust.deadZone ? x : 0
        var y = abs(y) > adjust.deadZone ? y : 0
        if adjust.instant {
            let magnitude = hypot(x, y)
            if magnitude > 0 {
                let floor = min(max(-adjust.negativeDeadzone, 0), 0.25)
                let clamped = min(magnitude, 1)
                let output = floor + clamped * (1 - floor)
                let scale = output / magnitude
                x = min(max(x * scale, -1), 1)
                y = min(max(y * scale, -1), 1)
            }
        }
        if adjust.invertX { x = -x }
        if adjust.invertY { y = -y }
        return (x, y)
    }

    static func gameTrigger(_ value: Float) -> Float {
        let clamped = clampTrigger(value)
        return clamped > triggerFloor ? clamped : 0
    }

    /// Menu navigation. Positive Y stays up, which is what GameController wants.
    /// A resting stick borrows the D-pad so the pause menu can be moved without a stick.
    static func menuLeftStick(from state: SteamGamepadState, deadZone: Float) -> (x: Float, y: Float) {
        var x = clampStick(state.leftStick.x)
        var y = clampStick(state.leftStick.y)
        if abs(x) <= deadZone { x = 0 }
        if abs(y) <= deadZone { y = 0 }
        let rest: Float = 0.25
        if abs(x) < rest, abs(y) < rest {
            let dx: Float = state.isPressed(.dpadRight) ? 1 : (state.isPressed(.dpadLeft) ? -1 : 0)
            let dy: Float = state.isPressed(.dpadUp) ? 1 : (state.isPressed(.dpadDown) ? -1 : 0)
            if dx != 0 || dy != 0 {
                x = dx
                y = dy
            }
        }
        return (x, y)
    }

    static func menuRightStick(from state: SteamGamepadState, deadZone: Float) -> (x: Float, y: Float) {
        var x = clampStick(state.rightStick.x)
        var y = clampStick(state.rightStick.y)
        if abs(x) <= deadZone { x = 0 }
        if abs(y) <= deadZone { y = 0 }
        return (x, y)
    }

    static func clampStick(_ value: Float) -> Float { min(1, max(-1, value)) }
    static func clampTrigger(_ value: Float) -> Float { min(1, max(0, value)) }
}
