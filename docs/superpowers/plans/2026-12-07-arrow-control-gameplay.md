# Arrow-Control Endless Faller Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace slingshot gameplay with a top-down faller controlled by hold-left/hold-right arrows, collecting stars, bouncing off pegs and dying on spikes.

**Architecture:** `PlayScreen` keeps the existing world generation, scoring, shop cosmetics and death flow. Slingshot/pad/boost/aim state is deleted. A tiny pure helper owns horizontal speed smoothing so it can be tested without a scene. Two large hold-buttons feed a direction value into `_physics_process`.

**Tech Stack:** Godot 4.7.1, GDScript, existing `AppButton`, `SwingScore`, `SwingPeg`, `SwingHazard`, `MoodStore`.

**Spec:** `docs/superpowers/specs/2026-12-07-arrow-control-gameplay-design.md`

## Global Constraints

- Godot 4.7.1, portrait 1080×1920, adaptive margins, no new assets.
- Keep menu, shop, best runs, history, Journal and shared Stardust working.
- No slingshot, pads, aim line, boost, or drift death.
- Existing tests stay green; `test_swing.gd` is updated for the new mechanic.

## Review Focus

- **Both arrows held:** horizontal direction must be 0, not whichever pressed last.
- **Touch blocked by HUD:** arrow buttons are the only HUD controls that consume input; other HUD elements must not block touches.
- **Arrow buttons clipped:** bottom buttons stay clear of iPhone safe-area inset.
- **Spawn overlap:** ball must not die from a spike at the very start; existing 800 ms grace stays.
- **Death reset:** a new run starts at the top in a freshly generated world.

---

### Task 1: Horizontal movement helper

**Files:**
- Create: `game/scripts/game/ball_control.gd`
- Test: `other data/tests/test_swing.gd`

**Interfaces:**
- Produces: `class_name BallControl`, `const MAX_SPEED := 1050.0`, `const ACCEL := 4200.0`, `static func horizontal_velocity(current_x: float, direction: int, delta: float) -> float`.

- [ ] **Step 1: Write the failing test**

Add `test_ball_control(t)` to `test_swing.gd` and call it from `run()`:

```gdscript
func test_ball_control(t) -> void:
	t.nearly(BallControl.horizontal_velocity(0.0, 0, 0.1), 0.0, 0.01, "idle keeps zero")
	t.nearly(BallControl.horizontal_velocity(420.0, 0, 0.1), 0.0, 0.01, "release decays to zero")
	t.nearly(BallControl.horizontal_velocity(0.0, 1, 1.0), BallControl.MAX_SPEED, 0.01, "right reaches max")
	t.nearly(BallControl.horizontal_velocity(0.0, -1, 1.0), -BallControl.MAX_SPEED, 0.01, "left reaches max")
	t.nearly(BallControl.horizontal_velocity(BallControl.MAX_SPEED, 1, 0.1), BallControl.MAX_SPEED, 0.01, "clamps at max")
```

- [ ] **Step 2: Run tests to verify failure**

Run: `./scripts/run_tests.sh 2>/dev/null | grep -E "passed|FAIL"`
Expected: FAIL, `BallControl` not found or identifier not declared.

- [ ] **Step 3: Implement `BallControl`**

`horizontal_velocity` returns `move_toward(current_x, direction * MAX_SPEED, ACCEL * delta)` and clamps `direction` to `-1..1`.

- [ ] **Step 4: Run tests**

Run: `./scripts/run_tests.sh 2>/dev/null | grep -E "passed|FAIL"`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add game/scripts/game/ball_control.gd game/scripts/game/ball_control.gd.uid "other data/tests/test_swing.gd"
git commit -m "feat: add testable horizontal ball control"
```

---

### Task 2: Replace slingshot with arrow-controlled falling

**Files:**
- Modify: `game/scripts/screens/play.gd`
- Delete: `game/scripts/game/swing_pad.gd`, `game/scripts/game/swing_pad.gd.uid`
- Test: `other data/tests/test_swing.gd`

**Interfaces:**
- Consumes: `BallControl.horizontal_velocity(current_x, direction, delta)`.
- Produces: `PlayScreen._left_held: bool`, `PlayScreen._right_held: bool`, `PlayScreen._arrow_left: AppButton`, `PlayScreen._arrow_right: AppButton`.

- [ ] **Step 1: Remove slingshot state and behavior**

Delete pad/aim/boost/drag fields, `_build_menu` leftovers, `_on_pad_caught`, `_apply_pad_capture`, `_check_pads`, `_release`, `_try_boost`, `_spawn_pad`, drift death and all `SwingPad` references. Keep `journal_requested`, `menu_requested`, game-over panel, score, best, Stardust, shop cosmetics, trail, background, walls and death reset.

- [ ] **Step 2: Start the run falling**

`_reset_round(keep_panel := false)` must create a fresh ball, place it at `(screen_w / 2, start_y - 70)`, set `_cam_y` to `start_y + screen_h * 0.16`, regenerate the world, hide the game-over panel unless `keep_panel`, clear both held flags, and leave the ball unfrozen. Remove `_aiming`, `hint`, grace-only aiming logic.

- [ ] **Step 3: Generate stars, pegs and spikes only**

`_spawn_chunk(y)` always spawns 4 `SwingPeg`, 3 `SwingScore` with value `randi_range(1, 3)`, and `clampi(1 + int(depth / 6000), 1, 4)` `SwingHazard`. Keep minimum spacing from each other where cheap; no pads. Keep `_cleanup()` removing invalid and off-screen nodes.

- [ ] **Step 4: Add arrow buttons**

Build two `AppButton`s in the HUD CanvasLayer:

- text `←` / `→`, style `secondary`, minimum size `Vector2(UiScale.px(120), UiScale.px(110))`
- anchors bottom-left and bottom-right; offsets use `UiScale.px(24)` side margin and `max(UiScale.px(24), safe_area.bottom + UiScale.px(12))` bottom margin
- `button_down` sets `_left_held` / `_right_held`; `button_up` clears it
- hide both while the game-over panel is visible

- [ ] **Step 5: Drive horizontal velocity**

In `_physics_process(delta)`, when not game over:

```gdscript
var direction := int(_right_held) - int(_left_held)
if Input.is_action_pressed("ui_left"):
	direction -= 1
if Input.is_action_pressed("ui_right"):
	direction += 1
direction = clampi(direction, -1, 1)
_ball.linear_velocity.x = BallControl.horizontal_velocity(_ball.linear_velocity.x, direction, delta)
```

Do not change vertical velocity. Keep walls, trail and world scroll.

- [ ] **Step 6: Keep scoring and death**

Score stars still call `_on_score_collected`. Spikes call `_finish_game`. On finish add star score + `int(depth / 10.0)` depth bonus, save best and run, award Stardust, show panel, then prepare a fresh top world behind it. Remove all pad/pad-grace code.

- [ ] **Step 7: Update tests**

Remove `test_pads_and_pegs`; add `test_ball_control` call in `run()`. Keep `SwingPeg` bounce assertion (`< 0.8`). Add a test that `SwingPeg` and `SwingHazard` exist and hazards have no `collected` signal is unnecessary; keep tests focused.

- [ ] **Step 8: Run suite**

Run: `./scripts/run_tests.sh 2>/dev/null | grep -E "passed|FAIL"`
Expected: 0 failures.

- [ ] **Step 9: Headless play probe**

Create a temporary probe that starts the game, holds right for 0.5 s, verifies ball x increased, holds left, verifies x decreased, checks generated chunk has pegs/stars/hazards and no pads, forces `_finish_game`, then verifies new ball is at `start_y - 70` and panel visible. Remove the probe afterwards.

- [ ] **Step 10: Commit**

```bash
git add game/scripts/screens/play.gd game/scripts/game "other data/tests/test_swing.gd"
git commit -m "feat: replace slingshot with arrow-controlled faller"
```

---

### Task 3: Visual verification

**Files:**
- Modify: `Screenshots/swing_gameplay.mp4` (untracked demo)

- [ ] **Step 1: Record a short headless movie**

Use the existing `--write-movie` setup at 1080×1920, showing menu → Play → hold right → collect/bounce → death panel. Keep the temp driver out of git.

- [ ] **Step 2: Inspect frames**

Check arrow buttons are fully visible with margins, no clipping, HUD readable, ball bounces off pale pegs, yellow stars visible, red spikes distinct.

- [ ] **Step 3: Run full suite and commit only code/tests**

Run: `./scripts/run_tests.sh 2>/dev/null | grep -E "passed|FAIL"`
Expected: 0 failed. Leave the video untracked unless asked.
