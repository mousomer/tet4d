# Login Landing Design Reference

Role: design reference for the login landing screen
Status: active; not implemented in the game
Account and privacy rules: `docs/plans/login_landing_plan.md`, which win over these images

This folder is a copy of the approved design, so work on the screen does not
depend on a private Claude artifact. The owner approved it with the plan at
`a7b5e414`. Copied on 2026-12-25 from artifact version `1798218511-acd8`.

| Files | What they are |
| --- | --- |
| `*.webp` | The ten screens, drawn from the source at the design's own sizes |
| `source/Main.dc.html` | The whole design: layout, colours, wording, and the glass-board drawing |
| `source/*.dc.html`, `source/canvas.json` | One starting state per screen, and the screen sizes |
| `current_2026_12_25/` | The game's own login screen on that date |

The source needs the Claude design editor to run. It is kept to be read. The
images were drawn from it by a small script that filled in its template.

## Keep from the design

- Sign-in is the main action. Guest play takes one action from the first screen.
- Four glass boards, one per W slice, with a glowing piece across two of them.
- The Luminous colours of the graphical language, a visible label on each field,
  Show/Hide on passwords, and errors as text in a bordered box.
- In portrait the form is above the art.
- Shared devices: the device may remember a class code, never a username or password.
- Full keyboard use: tab order follows the screen, Enter submits, focus is visible.

## Replaced since approval

| In the images | Now |
| --- | --- |
| Birth month and year | Never collected. Optional age in completed years, only once authorised |
| Handedness and gender | Not collected |
| Create an account with any email | Class code only in the first pilot. School email is kept, switched off |
| Add a private email, Two ways to sign in | Kept, switched off until a later stage |
| Outfit and Inter fonts | The game's own font |

The plan at `a7b5e414` also adds "Stay signed in on this device" (off by
default), "Choose a new password" and "Skip for now". The images do not show them.

## The game today

The account functions work. The design is not implemented. Compared on
2026-12-25 with `school_landing.gd` at `f9391941`, on a 2560 × 1440 window at
display scale 2:

| Design | Game |
| --- | --- |
| A full landing screen | A pop-up window over the main menu |
| Opens ready to use | **Defect:** opens 100 × 100 in the top left corner at launch, in all four launches tried. It has the right size when reopened. Cause not established |
| Form fits its panel | The notice is cut off and the form scrolls sideways |
| Glass boards, logo and Luminous colours | None. Default grey controls |
| Two choices: class code or email | A list of seven forms, including teacher and reset forms |
| Create account and Forgot password are visible | Both are entries in that list |
| A label above each field | Placeholder text only, which disappears on typing |
| Show/Hide on the password | None |
| Errors in a bordered box above the fields | Plain text below the buttons |
| An offline screen with Play as guest and Try again | One line of text. Guest play still works |
| Portrait layout | None |

Already in place: guest play in one action, Enter submits, controls 44 units
high, passwords cleared after use, first field focused.

## Separate UI task

Build the approved screen in Godot, with the replacements above. This is not
part of the backend hosting work and needs its own branch. The screen is
accepted when the owner compares captures with these images, and it works by
keyboard alone at 1280 × 720, 800 × 1280 and 700 × 480.
