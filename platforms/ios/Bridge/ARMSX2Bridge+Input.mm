// ARMSX2Bridge+Input.mm — pad, sticks, macros, rumble and button mapping
// SPDX-License-Identifier: GPL-3.0+

#import "ARMSX2BridgeInternal.h"
#import <GameController/GameController.h>
#import <MetalKit/MetalKit.h>

// Xcode names the generated Swift bridge header after the Swift module.
#import "ARMSX2iOS-Swift.h"

#include <SDL3/SDL.h>

#include "SIO/Pad/Pad.h"
#include "SIO/Pad/PadDualshock2.h"
#include "SIO/Pad/PadGuitar.h"
#include "VMManager.h"

#include "IOSRuntime.h"

// Steam Controller writes land here instead of setPadButton:, which remaps a Guitar pad.
// Port 1 has to be a DualShock 2. A Guitar Hero guitar keeps the SDL guitar path.
static PadBase* ARMSX2SteamDualShockPad()
{
    PadBase* pad = Pad::GetPad(0, 0);
    if (!pad || pad->GetType() != Pad::ControllerType::DualShock2)
        return nullptr;
    return pad;
}

static void ARMSX2ApplySteamStick(PadBase* pad, float x, float y, bool left)
{
    const float right = x > 0 ? x : 0.0f;
    const float left_axis = x < 0 ? -x : 0.0f;
    const float down = y > 0 ? y : 0.0f;
    const float up = y < 0 ? -y : 0.0f;
    const u32 right_idx = left ? PadDualshock2::Inputs::PAD_L_RIGHT : PadDualshock2::Inputs::PAD_R_RIGHT;
    const u32 left_idx = left ? PadDualshock2::Inputs::PAD_L_LEFT : PadDualshock2::Inputs::PAD_R_LEFT;
    const u32 down_idx = left ? PadDualshock2::Inputs::PAD_L_DOWN : PadDualshock2::Inputs::PAD_R_DOWN;
    const u32 up_idx = left ? PadDualshock2::Inputs::PAD_L_UP : PadDualshock2::Inputs::PAD_R_UP;
    pad->Set(right_idx, right);
    pad->Set(left_idx, left_axis);
    pad->Set(down_idx, down);
    pad->Set(up_idx, up);
    g_touchPadState[right_idx] = right > 0.01f;
    g_touchPadState[left_idx] = left_axis > 0.01f;
    g_touchPadState[down_idx] = down > 0.01f;
    g_touchPadState[up_idx] = up > 0.01f;
}

@implementation ARMSX2Bridge (Input)

+ (void)setPadButton:(ARMSX2PadButton)button pressed:(BOOL)pressed {
    PadBase* pad = Pad::GetPad(0, 0);
    if (!pad) return;

    // Guitar Hero mode: the on-screen pad follows the core's DualShock 2 layout for a guitar
    // (Cross=Blue, Circle=Red, Triangle=Yellow, Square=Orange, R2=Green, L2=Tilt, Up/Down=Strum).
    if (pad->GetType() == Pad::ControllerType::Guitar) {
        static constexpr int guitarMap[] = {
            PadGuitar::Inputs::STRUM_UP, PadGuitar::Inputs::STRUM_DOWN, -1, -1, // Up Down Left Right
            PadGuitar::Inputs::BLUE, PadGuitar::Inputs::RED,                    // Cross Circle
            PadGuitar::Inputs::ORANGE, PadGuitar::Inputs::YELLOW,               // Square Triangle
            -1, -1,                                                             // L1 R1
            PadGuitar::Inputs::TILT, PadGuitar::Inputs::GREEN,                  // L2 R2
            PadGuitar::Inputs::START, PadGuitar::Inputs::SELECT,                // Start Select
        };
        if ((int)button >= 0 && (int)button < (int)(sizeof(guitarMap)/sizeof(guitarMap[0])) && guitarMap[(int)button] >= 0)
            pad->Set(static_cast<u32>(guitarMap[(int)button]), pressed ? 1.0f : 0.0f);
        return;
    }

    static const u32 buttonMap[] = {
        PadDualshock2::Inputs::PAD_UP,       // Up
        PadDualshock2::Inputs::PAD_DOWN,     // Down
        PadDualshock2::Inputs::PAD_LEFT,     // Left
        PadDualshock2::Inputs::PAD_RIGHT,    // Right
        PadDualshock2::Inputs::PAD_CROSS,    // Cross
        PadDualshock2::Inputs::PAD_CIRCLE,   // Circle
        PadDualshock2::Inputs::PAD_SQUARE,   // Square
        PadDualshock2::Inputs::PAD_TRIANGLE, // Triangle
        PadDualshock2::Inputs::PAD_L1,       // L1
        PadDualshock2::Inputs::PAD_R1,       // R1
        PadDualshock2::Inputs::PAD_L2,       // L2
        PadDualshock2::Inputs::PAD_R2,       // R2
        PadDualshock2::Inputs::PAD_START,    // Start
        PadDualshock2::Inputs::PAD_SELECT,   // Select
        PadDualshock2::Inputs::PAD_L3,       // L3
        PadDualshock2::Inputs::PAD_R3,       // R3
        PadDualshock2::Inputs::PAD_PRESSURE, // Pressure
    };

    if ((int)button < (int)(sizeof(buttonMap)/sizeof(buttonMap[0]))) {
        u32 idx = buttonMap[(int)button];
        if (idx != PadDualshock2::Inputs::PAD_PRESSURE || (pad->GetRawInput(idx) != 0) != pressed)
            pad->Set(idx, pressed ? 1.0f : 0.0f);
        // Update touch state so PumpMessagesOnCPUThread doesn't override
        if (idx < 64) g_touchPadState[idx] = pressed;
    }
}

+ (void)setLeftStickX:(float)x Y:(float)y {
    PadBase* pad = Pad::GetPad(0, 0);
    if (!pad || pad->GetType() == Pad::ControllerType::Guitar) return;
    // Convert axis (-1..+1) to individual direction values (0..1)
    const float right = x > 0 ? x : 0.0f;
    const float left = x < 0 ? -x : 0.0f;
    const float down = y > 0 ? y : 0.0f;
    const float up = y < 0 ? -y : 0.0f;
    pad->Set(PadDualshock2::Inputs::PAD_L_RIGHT, right);
    pad->Set(PadDualshock2::Inputs::PAD_L_LEFT, left);
    pad->Set(PadDualshock2::Inputs::PAD_L_DOWN, down);
    pad->Set(PadDualshock2::Inputs::PAD_L_UP, up);
    g_touchPadState[PadDualshock2::Inputs::PAD_L_RIGHT] = right > 0.01f;
    g_touchPadState[PadDualshock2::Inputs::PAD_L_LEFT] = left > 0.01f;
    g_touchPadState[PadDualshock2::Inputs::PAD_L_DOWN] = down > 0.01f;
    g_touchPadState[PadDualshock2::Inputs::PAD_L_UP] = up > 0.01f;
}

+ (void)setRightStickX:(float)x Y:(float)y {
    PadBase* pad = Pad::GetPad(0, 0);
    if (!pad || pad->GetType() == Pad::ControllerType::Guitar) return;
    const float right = x > 0 ? x : 0.0f;
    const float left = x < 0 ? -x : 0.0f;
    const float down = y > 0 ? y : 0.0f;
    const float up = y < 0 ? -y : 0.0f;
    pad->Set(PadDualshock2::Inputs::PAD_R_RIGHT, right);
    pad->Set(PadDualshock2::Inputs::PAD_R_LEFT, left);
    pad->Set(PadDualshock2::Inputs::PAD_R_DOWN, down);
    pad->Set(PadDualshock2::Inputs::PAD_R_UP, up);
    g_touchPadState[PadDualshock2::Inputs::PAD_R_RIGHT] = right > 0.01f;
    g_touchPadState[PadDualshock2::Inputs::PAD_R_LEFT] = left > 0.01f;
    g_touchPadState[PadDualshock2::Inputs::PAD_R_DOWN] = down > 0.01f;
    g_touchPadState[PadDualshock2::Inputs::PAD_R_UP] = up > 0.01f;
}

+ (void)applySteamControllerButton:(ARMSX2PadButton)button pressed:(BOOL)pressed {
    PadBase* pad = ARMSX2SteamDualShockPad();
    if (!pad)
        return;

    static const u32 buttonMap[] = {
        PadDualshock2::Inputs::PAD_UP,
        PadDualshock2::Inputs::PAD_DOWN,
        PadDualshock2::Inputs::PAD_LEFT,
        PadDualshock2::Inputs::PAD_RIGHT,
        PadDualshock2::Inputs::PAD_CROSS,
        PadDualshock2::Inputs::PAD_CIRCLE,
        PadDualshock2::Inputs::PAD_SQUARE,
        PadDualshock2::Inputs::PAD_TRIANGLE,
        PadDualshock2::Inputs::PAD_L1,
        PadDualshock2::Inputs::PAD_R1,
        PadDualshock2::Inputs::PAD_L2,
        PadDualshock2::Inputs::PAD_R2,
        PadDualshock2::Inputs::PAD_START,
        PadDualshock2::Inputs::PAD_SELECT,
        PadDualshock2::Inputs::PAD_L3,
        PadDualshock2::Inputs::PAD_R3,
        PadDualshock2::Inputs::PAD_PRESSURE,
    };

    if ((int)button < 0 || (int)button >= (int)(sizeof(buttonMap) / sizeof(buttonMap[0])))
        return;
    const u32 idx = buttonMap[(int)button];
    if (idx != PadDualshock2::Inputs::PAD_PRESSURE || (pad->GetRawInput(idx) != 0) != pressed)
        pad->Set(idx, pressed ? 1.0f : 0.0f);
    if (idx < 64)
        g_touchPadState[idx] = pressed;
}

+ (void)applySteamControllerLeftStickX:(float)x Y:(float)y {
    if (PadBase* pad = ARMSX2SteamDualShockPad())
        ARMSX2ApplySteamStick(pad, x, y, true);
}

+ (void)applySteamControllerRightStickX:(float)x Y:(float)y {
    if (PadBase* pad = ARMSX2SteamDualShockPad())
        ARMSX2ApplySteamStick(pad, x, y, false);
}

+ (void)applySteamControllerLeftTrigger:(float)left rightTrigger:(float)right {
    PadBase* pad = ARMSX2SteamDualShockPad();
    if (!pad)
        return;
    const float l2 = left > 0.0f ? left : 0.0f;
    const float r2 = right > 0.0f ? right : 0.0f;
    pad->Set(PadDualshock2::Inputs::PAD_L2, l2);
    pad->Set(PadDualshock2::Inputs::PAD_R2, r2);
    g_touchPadState[PadDualshock2::Inputs::PAD_L2] = l2 > 0.01f;
    g_touchPadState[PadDualshock2::Inputs::PAD_R2] = r2 > 0.01f;
}

+ (void)configureControllerMacroInputMask:(uint32_t)inputMask
                             modifierMask:(uint32_t)modifierMask {
    ARMSX2ConfigureControllerMacroInput(inputMask, modifierMask);
}

+ (void)consumeControllerMacroInputMask:(uint32_t)inputMask {
    ARMSX2ConsumeControllerMacroInput(inputMask);
}

+ (void)triggerDeviceHapticLarge:(NSUInteger)large small:(NSUInteger)small {
    if (VMManager::IsEmulationOnlyMode())
        return;

    // GameEventHaptics is @MainActor-isolated; dispatch to the main queue.
    dispatch_async(dispatch_get_main_queue(), ^{
        [SwiftUIHost triggerDeviceHapticWithLarge:large small:small];
    });
}

+ (void)testControllerRumble {
    ARMSX2_iOSTestGamepadRumble();
}

+ (void)setRuntimeHapticFeedback:(BOOL)enabled {
    ARMSX2SetHapticFeedbackEnabled(enabled);
}

// Gamepad button mapping
+ (void)startButtonCapture {
    s_capturedButton.store(-1);
    s_captureMode.store(true);
}

+ (void)stopButtonCapture {
    s_captureMode.store(false);
}

// Poll SDL gamepad from main thread (for settings screen when VM is not running)
+ (void)pollGamepadForCapture {
    if (!s_captureMode.load()) return;
    SDL_UpdateGamepads();
    // Keep gamepad open across polls to avoid open/close overhead
    static SDL_Gamepad* s_settingsGP = nullptr;
    if (!s_settingsGP) {
        int count = 0;
        SDL_JoystickID* ids = SDL_GetGamepads(&count);
        if (ids && count > 0) s_settingsGP = SDL_OpenGamepad(ids[0]);
        SDL_free(ids);
    }
    if (!s_settingsGP) return;
    if (!SDL_GamepadConnected(s_settingsGP)) {
        SDL_CloseGamepad(s_settingsGP);
        s_settingsGP = nullptr;
        return;
    }
    // SDL_PumpEvents required for GCController input to be processed
    SDL_PumpEvents();
    SDL_UpdateGamepads();
    for (int b = 0; b < SDL_GAMEPAD_BUTTON_COUNT; b++) {
        if (SDL_GetGamepadButton(s_settingsGP, (SDL_GamepadButton)b)) {
            s_capturedButton.store(b);
            break;
        }
    }
}

+ (int)capturedButton {
    return s_capturedButton.exchange(-1);
}

+ (void)setButtonMapping:(int)ps2Index toSDLButton:(int)sdlButton {
    if (ps2Index >= 0 && ps2Index < ARMSX2_GAMEPAD_MAPPING_COUNT) {
        s_buttonMap[ps2Index] = sdlButton;
        // Persist to INI
        if (ARMSX2HasBaseSettings()) {
            char key[32];
            snprintf(key, sizeof(key), "Button%d", ps2Index);
            Host::SetBaseIntSettingValue("ARMSX2iOS/GamepadMapping", key, sdlButton);
            Host::CommitBaseSettingChanges();
        }
    }
}

+ (int)getButtonMapping:(int)ps2Index {
    if (ps2Index >= 0 && ps2Index < ARMSX2_GAMEPAD_MAPPING_COUNT) return s_buttonMap[ps2Index];
    return -1;
}

+ (void)resetButtonMappings {
    std::copy_n(s_defaultMap, ARMSX2_GAMEPAD_MAPPING_COUNT, s_buttonMap);
    if (ARMSX2HasBaseSettings()) {
        ARMSX2EditBaseSettings([](SettingsInterface& si) { si.RemoveSection("ARMSX2iOS/GamepadMapping"); });
        Host::CommitBaseSettingChanges();
    }
}

@end
