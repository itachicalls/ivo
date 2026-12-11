# Style bible — Ivo and the Glass Orchard

The Somna is a held breath painted in oil and gouache, lit like a theater. Every object on screen is a finished painting, a rig built from one, or a light the engine casts. If a painting is missing, the room waits. Nothing is replaced with flat shapes, stock icons, or a wash of random gradients.

Cormorant Garamond (SIL Open Font License, Christian Thalmann) is the only type. It is used as light caught in the air, not as a menu skin.

## Form

Side view, painterly, theatrical. Brushwork stays visible. Edges are soft and specific, never a thick cartoon outline and never a photograph. Figures are asymmetrical, solemn, a little too thin. Beauty here is luminous and tired, not cute and not grimdark.

No existing game's characters, costumes, or compositions. No armor. No modern objects. No logos. No text baked into paintings. Hands hide in cloaks when a hand would be fussy. Feet are visible and planted.

Silhouettes must read at the size they are played:

- Ivo — a triangle of moth-silk and a round lantern. Porcelain half-mask, one amber crack. About 210 pixels tall at 1080p.
- Maren — a tall rectangle, heavy shoulders, moths pinned like medals. About 340 pixels.
- Cinder — a vertical ember with a child's proportions, no cloak. About 200 pixels.
- Wickling — a low soot-fox, one readable ember eye. About 96 pixels.
- Bell-Mantis — wider than Ivo, one glass blade. About 170 pixels.
- The Pear — a chapel of fruit, roots on the ground, a warm heart. About 560 pixels.
- Loom-Moth — a wide calm span of wings. About 300 pixels wide.
- Snuff-Beetle — a low horned shell, wider than it is tall. About 150 pixels wide.
- Husk-Moth — a dry moth, wings shut when it sleeps, open when it hunts the light. About 150 pixels.
- Mask-Gull — a front-on bird in a stolen face, wings spread. About 230 pixels.
- Weir Heron — a tall wader, one beak, facing right in the painting. About 260 pixels.
- Drowned Bell — a bell above, ribbons below, like a jellyfish. About 250 pixels.
- The Chorister — a bird the size of a chapel, perched on a bar, facing right. About 540 pixels.
- The Verger — a faceless keeper in a heavy coat, facing left. About 290 pixels.
- Song windows — a lit pane: a lamp, a keeper, a name. About 330 pixels.
- A cage and its reflection — the cage hangs; the reflection lies on the water and, remembered, bears weight.

Threats are wider than Ivo and have one weapon shape only: blade, beak, horn, a falling body, or the absence of a face.

## Color scripts

Colored shadow only: plum and indigo. Warmth belongs to lamps, fruit, wounds, and Cinder. Neutral gray is a mistake.

Glass Orchard, and the Drowned Aviary, the chapters built:

- Night `140C22`
- Dusk violet `2A1845`
- Plum shadow `4A2744`
- Indigo shadow `1E2A4A`
- Absinthe `9CB86A`
- Silver grass `C9D4C4`
- Amber `F0A14A`
- Lantern gold `F0C27A`
- Glass cyan `8FE7E0`
- Soot `1A1210`
- Porcelain `F3E6D8`
- Wick `E85D2C`
- Clear color behind everything `120A1A`

Drowned Aviary, as built: drowned teal `58E0C8`, mask-gold `FFD27A`, chapel glass, fog white, plum still in the shadows. The water is one painting, moving. A reflection is the same painting turned over, and it becomes solid only while the lantern is insisting.

Later regions, so they cannot drift when they are built:

- Ink Meridian — indigo paper, copper ink, pale moon, candle.
- City Under the Ribs — marrow ivory, venous rose, auditor black, nerve-gold.
- Salt Theater — bone, dried rose, spotlight amber, costume purple, salt glitter.
- Nursery — milk, bruise, butter, unfinished graphite. Gentle colors, unkind rooms.
- Blind Canopy — near-white gold, thin blue, wind, the eye as a dark lake.

## Materials

- Moth-silk: violet cloth with a green sheen, wings suggested in the hem, never a texture of sequins.
- Porcelain: the mask only. Hairline crack with warm light inside, not a glowing visor.
- Glass fruit: cyan skin, amber core, a moving sheen in-engine. The sheen is a highlight on a painting, not a substitute for one.
- Soot: soft, fibrous, a little warm at the edges. Wicklings and Cinder share this material so you can tell they are the same kind of unfinished.
- Stone and wood: only in the conservatory and the bridge, and even there the stone looks dreamed, not quarried for a platformer tileset.
- Silverpoint: the memory underneath oil. Warm paper `D9D0C4`, indigo pencil `2E3A5C`. It is pulled from the master painting so the drawing and the oil are the same composition. That is how an underdrawing works. It is not a second, mismatched picture, and it is not a grayscale filter.

## Light

The lantern is a real 2D light with a painted cookie, height enough to catch normals, and a plum shadow that never goes to black. Soot in the glass is the resource: as it spends, the light shrinks. There is no bar.

Memory objects crossfade from silverpoint to oil from that light. Collision agrees with the crossfade. A remembered arch holds. A forgotten one is only a drawing.

Glow is restrained. Fruit, the mask-crack, Cinder, and charged seeds bloom. The rooms themselves stay dusk. Windows and fruit in the conservatory have their own small lights so the house is already alive before Ivo understands why.

Normals are derived from each painting's value, so the lantern rakes across brushwork instead of sitting on top like a sticker.

## Motion

Ivo is one painting, rigged in the engine: the body leans into velocity, the lantern lags on a chain, moths live on the hem, the strike is the lantern drawing an arc. Landing puffs moths, not dust clouds. A hurt knocks the same moths loose and widens the mask crack.

Maren barely moves. When she says the name, she stops entirely.

Cinder hovers a finger's width off the floor and follows at a short distance. She flickers when the line is hers.

Wicklings settle in light and rush in the dark. The mantis telegraphs with its blade, then recovers, and only the recovery is an honest time to answer. The pear sweeps the floor slowly enough to walk out of. Nothing explodes.

Background plates are three layers at least: a far sky, a room painting that drifts, a near bough. Wind is a shader on the boughs. Fruit pulses with a slow shared breath, and after Cinder is born that breath becomes a heartbeat.

## Stagecraft

Backdrops are distant. They fade to plum at the bottom so the walked-on ground can be built from painted banks, ledges, arches, and spans. The ground you stand on is scenery, placed by hand, with collision fitted to the top of the paint. Foreground boughs frame the view and must not cover the player.

The camera looks ahead, shakes only as trauma squared, and never shows a health bar. The mask in the corner is the same porcelain as the face, and it cracks when Ivo does. Touch controls are rune rings of light, dim until a thumb is near, hidden on a keyboard until a touch happens. The mural is the map.

## Ship checklist

A painting ships only if all of these are true:

- The silhouette matches the cast list above.
- The palette stays inside the region script.
- Brushwork is oil or gouache, with tooth, not cel-shade and not a photo.
- Shadows are plum or indigo.
- No extra limbs, no plastic skin, no stock costume, no baked-in text.
- Sprites are isolated cleanly from a flat ground so they can be lit.
- Memory pairs share one composition.
- In the engine, the lantern changes the object. If it looks the same with the light off, it is not done.

If a piece fails, it is painted again or the beat is cut. The places built are the Conservatory, the Descent, the Wickling Glade, Tomb Row and the Bell Garden, the Bridge That Forgets, the Mourning Pear, the Weir Stair, the Flooded Nave, the Cage Loft, the Drowned Choir, the Ink Meridian, the City Under the Ribs, the Salt Theater, the Nursery of Unfinished Things, and the Blind Canopy.
