# Arrow-control endless faller

Date: 2026-12-07
Status: awaiting approval

## Intent

Replace the slingshot gameplay with a simple endless faller. The ball falls down,
the player moves it left and right with two on-screen arrows. The goal is to
collect yellow score stars, use pale plinko pegs for bounces, and avoid red
spikes that end the run. The why: the slingshot launch and pad relaunch were
unreliable on touch and hard to read.

## Goals

- Ball falls automatically from the top.
- Hold left/right arrow to move horizontally. Release to slow to a stop.
- Yellow stars add score and Stardust.
- Pale plinko pegs bounce the ball.
- Red spikes end the run immediately.
- World generates downward without end.
- Death returns the ball to a freshly generated world at the top.
- Existing menu, shop, best runs, history, Journal, visuals and wallet remain.

## Non-goals

- New art, new shop items, economy changes, Journal changes.
- Slingshot, pads, aiming, boost.

## Anti-goals

- Input that requires dragging from a moving object.
- Hidden or blocked touch zones.
- A run that continues after touching a red spike.

## Chosen approach

**A. Hold arrow for horizontal movement.** Two large translucent buttons sit at
the bottom left and bottom right. Holding a button accelerates the ball
horizontally; releasing decays horizontal speed to zero. The keyboard left/right
arrows also work. Rejected: tap impulses (harder to control on a phone) and
free drag (the mechanic being removed).

## Design

- `PlayScreen` drops slingshot aiming, pads, boost and the drift death.
- Ball starts above the first chunk and falls under gravity.
- Horizontal control targets `±MAX_H_SPEED` while held and `0` when released,
  using `move_toward` for smooth acceleration.
- Side walls keep the ball inside the shaft.
- Generation: chunks contain pale pegs, yellow stars and red spikes. Spike count
  grows with depth. Pegs and stars get sparser per area as depth grows.
- Score = collected star values + depth bonus at death. Stardust = score / 10.
- Spikes kill. Game over shows the result panel; a fresh world is prepared at
  the top behind it. Play Again starts the new run immediately.
- HUD keeps score, best, Stardust and Journal, adds the two arrow buttons.
- Removed: `SwingPad`, sling-specific tests, aim line, drag input, boost label.
- Trail, ball skin and backdrop shop selections still apply.

## Constraints

- Godot 4.7.1, 1080×1920 portrait, adaptive margins.
- No new assets.
- Keep 320 existing tests green; update swing tests for the new mechanic.

## Risks

- Horizontal speed and peg bounce need device tuning.
- Holding two arrows at once should cancel horizontal movement.
