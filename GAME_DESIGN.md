# Lantern Piazza — design notes

Working title for a renaissance-esque fantasy RPG. This document is the target. The Godot project next to it is only the first courtyard.

## The world

A city where magic is infrastructure. Mana crystals light the streets, and public transit runs on them, the way electricity runs through a modern city. That does not make everyone a mage. There are stonemasons, restaurants, accountants, watch patrols, and workshops. Mages are a profession and a political bloc, not the whole population.

Elves live in the city as one of its peoples. Homunculi are made things: servants and laborers grown in Veil workshops, with a crystal where a heart would be. They are common enough to be furniture of the street, and unusual enough that one loose in a piazza is an incident.

The player can join a faction, oppose it, or stay neutral. Factions have their own friendships and feuds. Helping one is often noticed by the others.

## The loop, mapped from Cyberpunk 2077

The reference is the structure of a night in Night City, not the tone. You are a capable person in a dense city. Work comes from people with agendas. How you finish it changes who will talk to you next. Power is something you install in yourself between jobs.

| Cyberpunk 2077 | This setting |
| --- | --- |
| Night City's districts | Walkable quarters of one city. The prototype is a single piazza in a trades quarter. |
| Fixers | Guild contacts. A mason, a Veil factor, a watch captain. They offer work that suits their faction. |
| Gigs | Jobs: a place, a problem, a payer, and a consequence for at least two factions. |
| Street cred | Reputation, stored per faction. High enough and they offer trust. Low enough and they shut doors or send people. |
| Cyberware | Enchantments worn on the body, and homunculus companions. Both are built, paid for, and maintained. They are not free magic. |
| Crafting | Alchemy: materials in, potions, oils, crystals, and modified spells out. |
| Perks and attributes | A small attribute set and skills. Dialogue, crafting, and combat read the same numbers. |
| Life paths and dialogue checks | Conversation with a cost. A check can be a skill, a reputation threshold, or a bribe. The city keeps the result. |
| The metro | Mana-crystal transit between districts. It is a civic service, not a spell you invent. |
| Guns and cars | Not the fantasy. Blades, tools, and a few practical spells. Walking the quarter is the default; transit is how you leave it. |

A job, beat by beat:

1. Someone with a faction offers work. You can take it, refuse it, or hear a rival's version.
2. You travel. The streets are full of people doing ordinary work. Most of them are not in the fight.
3. The job is a place and a decision. Fighting is one way through. So is a door, a bribe, or a conversation.
4. The place can stay changed: a lamp left dark, a workshop closed, a door you opened and nobody shut.
5. You are paid in coin, materials, or a favor. You spend that on alchemy, an enchantment, training, or a companion.
6. The next offer is different because of who now likes you.

## What this prototype already plants

These are deliberately small. They exist so the later systems have a type to plug into, not so the piazza is "done."

**Stats.** `StatsComponent` is health, mana, and mana regen for anyone who can be hurt or cast. The player and the homunculus both use it. Attributes and XP should be added here, not in a second health bar.

**Spells as data.** `Spell` is a resource: name, cost, damage, cooldown, speed, and a projectile scene. `SpellCaster` does not know what a bolt is. An enchantment later is a resource that copies a `Spell` and changes its numbers. Alchemy produces those resources.

**Interaction.** `Interactable` plus an on-screen "Press E" prompt. The door and the crystal lamp are the two examples, and they are two different kinds of impact: one changes passage, the other moves mana between the player and the street. A guild contact, a shop, and a transit crystal should be the same component.

**Factions.** A `Faction` resource lists who that faction is allied with or hostile to. `FactionManager` keeps the player's reputation as a number (hostile below -10, friendly at 20 or above, neutral between). Killing the Veil homunculus lowers the Veil and raises the City Watch, because those two are hostile to each other. The Masons are allied with the Watch and neutral toward the Veil, so they do not move. F1 shows the board. Joining a faction, later, is this number plus a quest flag — not a new system.

The three placeholder factions:

- **Guild of the Veil** — mages, crystal-cutters, homunculus workshops.
- **Masons' Guild** — stone, plaster, and the crews who set the lamps. They take anyone's contract.
- **City Watch** — the peace of the quarters. Wary of unlicensed magic, on civic terms with the masons.

## Suggested build order

Each step should be playable in this piazza before a new district exists.

1. Persist `FactionManager`, the lamps, and the door. The level script currently resets reputation on load so the sandbox does not carry a previous run. A save file replaces that reset.
2. One conversation with a consequence. A mason or a watch officer near the fountain. Two or three lines, one check, a reputation change through the API that already exists.
3. One job resource handed out by that contact: go somewhere in the piazza, do a thing, get paid in coin or a crystal. Success and failure each name a faction delta.
4. Skills on `StatsComponent`, and make melee damage and the mana bolt read them. Show the level somewhere quiet. No talent-tree UI until the numbers matter.
5. A bag and an alchemy recipe that duplicates `mana_bolt.tres` into a stronger or cheaper spell and equips it on `SpellCaster`.
6. An enchantment slot and, separately, a homunculus that follows the player using the existing fighter pieces.
7. A `NavigationRegion3D` so the homunculus walks around the fountain instead of into it. Then a second, small district and a transit interactable that moves the player there.

Animated character models replace the `Visual` node last. Collision shapes and the state machine stay. Root motion can wait until the gameplay loop above is fun with capsules.
