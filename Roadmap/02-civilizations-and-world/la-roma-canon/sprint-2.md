---
epic: la-roma-canon
sprint: 2
title: "Archetype art"
stories_total: 2
---

# The La Roma canon: archetypes, traits, events and voice · Sprint 2: Archetype art

**Status:** 🟦 In review

## Stories

### ✅ S2.1 Battlefield sprites

As an RTS player, I recognize each archetype by silhouette: 12 archetypes as team-coloured pixel sprites at the current unit scale, with idle, walk and attack frames to the sprite animation spec, made through the owned art pipeline with manifest and licence trace. Done when they're distinguishable in a grayscale lineup and load in the RTS art catalog.

### ✅ S2.2 Cards, portraits and icons

As a pocket player, I see the same cast as cards and portraits: 12 card portraits, 9 trait icons, an icon per event, and four apartment-stage illustrations (rooftop room to rooftop bar). They go in the asset manifest with a visual QA sheet.

## Builder notes · 2026-12-04

All art is cut from the owner's concept boards by `scripts/export-canon-art.mjs` and traced in `game/assets/canon-pack.json`; the [visual QA sheet](../../../docs/screenshots/canon/cast.jpg) includes the grayscale lineup. The boards draw real frames for the Taquero, Godín, Asambleísta, Ciclista and Repartidor; the others are one drawing posed into idle, two walk frames and an attack. Team color is an outline around the sprite, so it survives any palette. The Barista fights from a coffee cart and the Mirrey from a truck, which is also what keeps their silhouettes apart.
