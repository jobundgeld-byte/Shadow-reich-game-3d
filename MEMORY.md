# Shadow-Reich 3D — Projekt-Memory

## Stand
- **Version 1.0 3D** (2026-12-12): 3D-Dorf, Third-Person-Kamera (wie Metin2), 3D-Kampf, Schatten-Kristall, Shop, Klassen, alle Systeme portiert (Quests, Erfolge, Gilden, Ausrüstungs-Katalog 55+, Story bis Level 100). **24/24 Tests bestanden.**
- Repo: https://github.com/jobundgeld-byte/Shadow-reich-game-3d (Branch master)
- Release: https://github.com/jobundgeld-byte/Shadow-reich-game-3d/releases/tag/v1.0-3d (APK 48 MB, signiert)
- 2D-Version bleibt bestehen: ~/workspace/shadow-reich-game/ (Repo Shadow-reich-game)

## Technik
- Godot 4.3, 3D, GL Compatibility, 1280×720, Touch.
- Spieler: CharacterBody3D, Kapsel + Kopf + Schwert aus Primitiven, Third-Person-Kamera (SpringArm-ähnlich, Kamera hinter dem Charakter, -20° von oben, FOV 60).
- Gegner: CharacterBody3D (Schleim = Kugel grün, Wolf = Kapsel grau), Aggro, Angriff, Drops.
- Kristall: StaticBody3D, Prisma (Oktaeder-ähnlich), violett leuchtend, HP 50, Respawn 30 s.
- Welt: Boden-Ebene 60×60, 3 Häuser (Box + Prisma-Dach), 20 Bäume (Zylinder + Kugel), Weg in der Mitte, Himmel (ProceduralSky, lila Dämmerung), Sonne (DirectionalLight3D mit Schatten).
- Systeme portiert (gleiche Dateien wie 2D): quests, achievements, classes, bonuses, guilds, admin, crafting, ideas, chat, equipment_catalog, item.
- Tests: scripts/test_3d.gd (24 Checks).

## Rechtssicher
- 100% eigene Namen/Designs, keine Metin2-Assets/Texte kopiert. Keine kopierten Grafiken (alle 3D-Modelle aus Godot-Primitiven gebaut).
- Hinweis im Spiel: "Eigenständiges Spiel. Nicht verbunden mit, nicht gesponsert von, nicht genehmigt von WEBZEN oder Gameforge."

## Nächste Schritte
- Touch-Joystick (Android-Steuerung) + ANGRIFF-Button für Touch.
- Kristall-Wald, Höhle, Arena als 3D-Maps portieren.
- Gilden-Panel, Quest-Panel, Werkbank, Item-Shop, Admin-Panel als 3D-UI portieren.
- Upgrade +1 bis +9 in 3D.
- Mini-Shadow Pet (3D).
- Multiplayer-Server (kostet Geld, nur mit Bennys Ja).

## Realistischer Charakter (2026-12-12)
- Benny: Upgrade auf realistisch/semi-realistisch wie Genshin/Fortnite Mobile, 60 FPS. ERST NUR Charakter, Screenshots vorne/hinten/Laufen, Welt erst nach seinem "Der sieht real aus".
- scripts/character_model_3d.gd: Schatten-Krieger ~1,85 m, Gelenk-Hierarchie (Hüfte/Torso/Kopf/Schultern/Ellenbogen/Hüften/Knie), gemaltes Gesicht (assets/textures/face.png: Augen/Brauen/Nase/Mund/Stoppeln/Narbe) + 3D-Nase/Ohren, Haare (Kappe+Fransen+Seiten+Rücken), PBR-Rüstung (dunkler Stahl + Gold, Pauldrons 3-lagig, Brustpanzer, Faulds, Tabard mit Halbmond, Cape mit Halbmond+Goldsaum), Leder-Gürtel/Stiefel mit Stahlkappe, Schwert (Metallklinge, violette Schneide, Gold-Parierstange, Edelstein). Texturen selbst generiert (PIL, 512px): skin/face/hair/steel/dark_steel/gold/leather/cloth/tabard/cape/grass.
- Animationen prozedural: Idle (Atmen), Lauf (Arme/Beine/Cape), Angriff (Ausholen+Schlag), Hit (Zucken).
- Showcase: scripts/character_showcase.gd rendert echte Screenshots via Xvfb+Mesa (screenshots/krieger_vorne|hinten|laufen.png). Godot-BoxMesh-UVs sind ein Netz (keine volle Textur pro Face) -> Tabard als QuadMesh.
- Commit 6b4b443, gepusht. Wartet auf Bennys Urteil, bevor Welt realistisch umgebaut wird.
