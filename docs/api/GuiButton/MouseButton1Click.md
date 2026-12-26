# GuiButton.MouseButton1Click

**Class:** `GuiButton` (inherited by `TextButton` and `ImageButton`)  
**Member type:** Event  
**Signature:** `GuiButton.MouseButton1Click: RBXScriptSignal`  
**Parameters:** None  
**Returns:** No return value; this is an event signal.

## Quick guide

**Use it when:** You want to detect a completed left mouse-button click on a Roblox GUI button.

**Roblox Luau:**
```lua
button.MouseButton1Click:Connect(function()
    print("Clicked!")
end)
```

**Godot 4:**
```gdscript
button.pressed.connect(_on_button_pressed)

func _on_button_pressed() -> void:
    print("Clicked!")
```

**Remember:** Roblox's `MouseButton1Click` is mouse-only. For mouse, touch, and gamepad activation in Roblox, use `Activated`. Godot's `pressed` is a general button-activation signal, so it is not an exact match.

## Full guide

## What it does

Fires when the user completes a left mouse-button click on a Roblox GUI button. The pointer must be inside the button when the mouse is pressed and must still be inside when the mouse is released. If the pointer leaves the button before release, this event does not fire.

This is an event, not a method call. Connect a callback with `:Connect()`.

## Roblox Luau example

Assume a `TextButton` named `MyButton` is inside the LocalScript's parent:

```lua
local button = script.Parent:WaitForChild("MyButton")

button.MouseButton1Click:Connect(function()
    print("Button clicked!")
end)
```

## Godot equivalent (GDScript 4.x)

Create a `Button` node named `MyButton`, attach this script to a parent Node, and connect the Godot button's `pressed` signal:

```gdscript
extends Control

@onready var button: Button = $MyButton

func _ready() -> void:
    button.pressed.connect(_on_my_button_pressed)

func _on_my_button_pressed() -> void:
    print("Button clicked!")
```

The callback is connected in `_ready()`; Godot calls it when the Button emits its `pressed` signal.

## Side-by-side comparison

| Roblox | Godot |
|---|---|
| `TextButton` / `ImageButton` | `Button` (or another `BaseButton` control) |
| `MouseButton1Click` event | `pressed` signal |
| `:Connect(function() ... end)` | `.pressed.connect(callback)` |
| `script.Parent:WaitForChild("MyButton")` | `$MyButton` node path |

The concepts are similar, but the APIs are not identical. Godot's `pressed` signal is the closest simple Button-control equivalent for ordinary activation.

## Important: MouseButton1Click versus Activated

Roblox also provides `GuiButton.Activated`. For new cross-platform Roblox UI, `Activated` is usually the better event because it supports mouse, touch, and gamepad UI activation.

```lua
local button = script.Parent:WaitForChild("MyButton")

button.Activated:Connect(function(inputObject, clickCount)
    print("Activated!", clickCount)
end)
```

Godot's `Button.pressed` signal is likewise intended for button activation through the control's supported UI input/navigation paths. For a Roblox-like platform targeting desktop, mobile, and VR, the compatibility layer should preserve the distinction between a specifically mouse-only event and a general button-activation event.

## Godot compatibility requirements

The Godot-backed Roblox API should:

1. Expose `MouseButton1Click` as a connectable RBXScriptSignal on compatible GuiButton Instances.
2. Fire it only for a completed left mouse click that begins and ends within the button's bounds.
3. Not fire it for touch or gamepad activation; those belong to the broader `Activated` behavior.
4. Respect visibility, enabled state, input capture/consumption, and GUI layering.
5. Disconnect callbacks when the owning Instance is destroyed.
6. Keep the Roblox signal contract separate from Godot's underlying `pressed` signal. Do not blindly map every Godot activation to `MouseButton1Click`.

## Related APIs

- `GuiButton.Activated` — multi-platform button activation.
- `GuiButton.MouseButton1Down` — fires when the left mouse button is pressed on the button.
- `GuiButton.MouseButton1Up` — fires when the left mouse button is released over the button.
- `UserInputService.InputBegan` — lower-level input event.

## Official references

- [Roblox Creator Hub — GuiButton](https://create.roblox.com/docs/reference/engine/classes/GuiButton)
- [Godot 4 — Button](https://docs.godotengine.org/en/stable/classes/class_button.html)
- [Godot — Using signals](https://docs.godotengine.org/en/stable/getting_started/step_by_step/signals.html)

This page documents the intended compatibility behavior. It does not claim that this project's implementation already supports the event.
