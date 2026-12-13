# The light moves first — direction and production record

## 1. Audit before production

Source: the main scene, room and actor scripts, story and style bibles, existing tour frames (including handset, action and UI), painted masters and play logs. These are observations of the build, not a device performance certification.

Godot 4.7 Mobile, HDR 2D, expanding 1920×1080 canvas. `main.gd` builds one room at a time around a persistent keeper, follower, speech, HUD and Director. PNG paintings and derived normals, parallax, shader deformation and sprung attachments are the rig; there is no film player or 3D camera. Python prepares the art and sound. Ogg beds crossfade, WAV takes play through pooled voices. Keep the existing Cormorant type, lantern cookie, oil/silverpoint collision agreement, footfalls and cloak timing.

The strongest storytelling is reversible: a bridge costs light going out and gives it back on the return. The weakest cuts are hard room swaps, simultaneous narration and reveal, and changing an already-held camera target in one tick. The plate pivot only moves the image by the zoom surplus. The same dissolve and near-white flash serve very different decisions. Cinder speaks before her entrance; her follower starts at the room spawn. The Pear rewrites the birth light every frame. The second chapter rolls the entire end credits before the Ink door. HUD counters remain over live scenes.

Play risks: never take the camera during a leap, borrowed road crossing, reflection, wind band or attack recovery. A held input can carry into a door. Touch needs a clear way out without losing finger releases. Pause lacks directional pad navigation. Speech's minimum width fights the handset clamp. Revisions and travel must not leave a staged camera. Existing `--play` follows the Orchard out and back with invulnerability, `--simulate` exercises later mechanics and isolated jumps, sometimes with weather stopped. Neither proves a continuous seven-region clear. Baseline logs include shutdown leaks. No handset GPU timings are available.

## 2. Direction

Treat the lantern as a speaking role. A lifted wrist precedes recognition; a lowered one follows loss. Keep the mask, chain, hem and boots on the same rig. Night #140C22, plum #4A2744 and indigo #1E2A4A frame porcelain #F3E6D8. Amber #F0C27A belongs to a living answer. Keep teal water, copper ink, venous rose, salt footlights, milk and graphite, then thin gold distinct. A light change must have a source. One pulse or a few moths, never a permanent new particle layer. Use the existing recorded glass, cloth and bell at different distances; withdraw the bed for the missing word. No new explanation or choice menu.

## 3–5. Shot list and order of work

1. Prototype at the **Pear**. The seed alone speaks first. Separate the figures on the ground, lift the lantern, let the child resolve in the gap, then wait for her. Inspect actual rendered close and wide frames before extending the grammar.
2. **Conservatory**: the painted handoff becomes a living lantern. Look from Ivo to Maren. On return, stop her movement at the unfinished word. Let the mural answer; don't end the book here.
3. **Descent, Glade, Tombs, Bridge**: protect the leap, vine and seed sightlines. Reveal the bell before the blade moves. Bring Cinder's pulse home across the seeds. No forced cuts going back.
4. **Weir, Nave, Loft, Choir**: let reflection, the hanging bell and abandoned cages carry the approach. Rise from the windows to the singer. Make the interrupted song and the erased person different losses.
5. **Ink, Ribs**: the desk and handwriting precede the hands. Follow the clerk's reading light from wax to eye. **Salt**: match two silhouettes across the footlights. **Nursery**: let the unfinished daughter face the pair from the far bank.
6. **Canopy**: hold on empty space or turn upward. Duty reverses the opening crack; speech leaves the field still; sharing releases light toward the door. Preserve the implemented four mercies, two syllables and four verbs, the withheld name and all three paths to credits.
7. Inspect the framing, safe areas, input release, audio returns and transitions at speed. Favor one-shot, escapable reveals over repeated interruptions. Keep the same room assets; avoid extra viewports, screen copies and duplicated character paintings.

## 6. Acceptance

Check actual rendered shots as well as simulation. Exercise ordinary and interrupted playback, room changes, both choir outcomes, all endings and return to title. Record which routes were traversed and which were only staged. A passing bot cannot certify emotional pacing, audio balance, phone thermals or unassisted difficulty.

### Build review — Godot 4.7 stable, Windows

- **Reel:** `--tour --room=cinema` captures 57 moments in `tour_shots/film_*.png`; add `--phone` for `hand_*.png`. `--room=birth` isolates the Pear. The reel deliberately places Ivo for individual shots and sets up branches. It tests the four opening paintings, wake, door, six encounters, Cinder, first return, both Choir outcomes, hands, three finales, credits and title. It taps out of a reveal, checks that revisiting doesn't replay it, abandons a conversation from pause and re-enters it, and checks that a mid-leap song resolution doesn't drop Ivo while the camera is away.
- **Review corrections:** reduced the birth flare, grounded the letter on the desk, let the overhead gallery clear the actors, extended chains beyond the Choir frame, finished the cut-off tail silhouette and returned control only after the song's camera comes home. Maren's conversations now commit their flags at the story beat instead of on entry. At the end, the sky darkens over the credits and opens onto the title, never back onto the summit.
- **Mechanics:** `SIM_OK` includes damage, movement, vines, mirror/seed interactions, reflections, borrowing, later routes and all three ending skips. Some jumps are isolated with wind or moving platforms held still.
- **Continuity:** `PLAY_OK` covers the Orchard outward and home, including the Pear puzzle and the first flower. `BOOK_OK` continues through all 15 rooms to Tended via the actual doors and progression checks. It uses invulnerability, velocity assists over selected gaps, lantern and guard refills and panel skips. Spoken and Shared were staged separately, not reached by two additional full runs.
- **Touch:** `--tour --phone --room=title`, `--room=runes` and `--room=conservatory` exercise the visible title, prologue skip and first conversation, leap, held lantern, thumb movement, release, pause/resume and world listening. The test uses the displayed stick and Resume positions. Failed checks return a nonzero status. Phone layout is a 1024×480 desktop window, not native hardware.

Run from the project root. Test saves are isolated by process ID. Do not run two captures with the same output prefix concurrently. Expect `SIM_OK`, `PLAY_OK` followed by `BOOK_OK`, and `CINEMA_OK` for each reel. The frame caps are watchdogs, not pass criteria.

```powershell
Godot_v4.7-stable_win64_console.exe --headless --path . --fixed-fps 60 --quit-after 35000 -- --simulate
Godot_v4.7-stable_win64_console.exe --headless --path . --fixed-fps 60 --quit-after 65000 -- --play --book
Godot_v4.7-stable_win64_console.exe --path . --fixed-fps 30 --disable-vsync --quit-after 7000 -- --tour --room=cinema
Godot_v4.7-stable_win64_console.exe --path . --fixed-fps 30 --disable-vsync --quit-after 7000 -- --tour --phone --room=cinema
```

### Environmental continuity

`SomnaRoom` composes the playable room first. `scripts/rooms/atmosphere.gd` then dresses that room from the existing paintings. The scenery owns no colliders, input, progression or random placement. Place new marks relative to the walk, not the window. Keep the dark foreground out of landing zones and the brightest value on the subject. The 0.74× and 1.16× planes sit between the original distant paintings, playable space and nearest framing boughs. They are created only where used.

- In the hall, ground the doors on the suspended gallery. In the Orchard, let the arch clear the banks as Ivo crosses. The Glade's lines must remain continuous through the swing. Leave the Bridge open; the way back is warmer than the way out.
- In the Aviary, keep the gaps cold between candle pools. The real swinging lantern lights the fog, motes and water. The broken reflection belongs to the back pass only, so it cannot read as a foothold. Check the empty perches on both returns.
- Keep one moon above the Ink crossing. Leave the central arches open in Ribs. In Salt, the costume rails stop before the meeting under the arch. In the Nursery, only the paper turns, not the cot. Keep roots oblique and pale behind the climb.
- The door follows the wick. Change the local light at the edge of the iris only under full ink. Hand the ambience over at equal power over 2.4 seconds, retaining the current track position when the room uses the same bed.

For a repeatable framing check, run both tours sequentially, then use Pillow to assemble the contact sheets. Expect 86 marks per layout, in walking order from Conservatory to Canopy. `--room=glade` isolates a room for iteration. The landscape tour suppresses chapter cards and encounter starts, retains prompts, and places Ivo directly at each mark; it complements rather than replaces the playable route and film tests.

```powershell
Godot_v4.7-stable_win64_console.exe --path . --fixed-fps 30 --disable-vsync --quit-after 4200 -- --tour --landscapes
Godot_v4.7-stable_win64_console.exe --path . --fixed-fps 30 --disable-vsync --quit-after 4200 -- --tour --phone --landscapes
python3.14 tools/sheet.py --landscapes
```

Inspect `tour_shots/_place_atlas.jpg` and `_phone_place_atlas.jpg`, then open the matching `place_<room>_<index>.png` or `phone_place_<room>_<index>.png` to judge edges, light and legibility. Use clean captures: the sheet tool reads all matching PNGs on disk.

### Motion and interface review

Keep the player's authored pendulum and turn in `flip/hand` for light tests. The visible wrist, beam, moths and lighting follow the flame instead. Sample real inputs, including a reversal while holding X. Check the chain against the sleeve, the contact foot against the floor, and the lead into each of the three arcs. Both motion tours use **30 fps** for their input marks. The second writes a continuous take for the WebP preview.

```powershell
Godot_v4.7-stable_win64_console.exe --path . --fixed-fps 30 --disable-vsync -- --tour --room=motion
Godot_v4.7-stable_win64_console.exe --path . --fixed-fps 30 --disable-vsync -- --tour --room=motion --reel
python3.14 tools/sheet.py --motion
Godot_v4.7-stable_win64_console.exe --path . --fixed-fps 60 --disable-vsync --resolution 640x360 res://tools/enemy_review.tscn -- --tour
Godot_v4.7-stable_win64_console.exe --path . --fixed-fps 30 --disable-vsync res://tools/flex_qa.tscn -- --tour
Godot_v4.7-stable_win64_console.exe --path . --fixed-fps 30 --disable-vsync -- --tour --room=menus
Godot_v4.7-stable_win64_console.exe --path . --fixed-fps 30 --disable-vsync -- --tour --room=menus --phone
```

Inspect `tour_shots/ivo_motion.webp`, `_motion.jpg`, `enemy_pose_*.png`, and `flex_motion.png`. The creature review stages encounters, including nonlethal resolutions; the flex fixture checks the painted suspension against the original gameplay endpoints. Check `ui_*.png` and `touch_ui_*.png` for safe-area spacing. The menu review cancels a restart, resumes a test checkpoint, checks the mixer, spends a thread, turns to an undiscovered page and resumes. It injects input events, not physical hardware. Test mode never saves preferences to the player's settings.

**Open release gates:** play the full routes without assists, listen at normal speed on headphones and small speakers, test a physical controller and representative phones (safe areas, suspend/resume, frame times and thermals). Ask fresh players what they noticed at the first return and what they thought the last image meant before offering any interpretation. Fixed-step renders on a desktop GPU are not a mobile performance measurement.
