# ZCorpse shack v2 — Kilnz DSL. Same footprint as v1 (8 x 6, 4.2 m walls,
# door gap 2.8 x 2.6 on +Z, roof slabs +-20 deg), plus the detail v1 lacked:
# chimney, window frames + shutters, door frame + ajar door, porch railing
# and steps, corner trim, fascia, sign board. Colors are linear (sRGB input
# converted) so the Godot import stores the intended albedo.
# Run: cat shack-v2.dsl | ./kiln --headless --repl   (from mem20kilnz/engine)

# --- v1 base: walls, roof, porch ---
create cube BackWall size 8 4.2 0.3 at 0 2.1 -3
create cube SideWallL size 0.3 4.2 6 at -4 2.1 0
create cube SideWallR size 0.3 4.2 6 at 4 2.1 0
create cube FrontWallL size 2.6 4.2 0.3 at -2.7 2.1 3
create cube FrontWallR size 2.6 4.2 0.3 at 2.7 2.1 3
create cube Lintel size 2.8 1.6 0.3 at 0 3.4 3
create cube RoofFront size 9.2 0.25 3.8 at 0 4.9 1.6
rotate RoofFront -20 0 0
create cube RoofBack size 9.2 0.25 3.8 at 0 4.9 -1.6
rotate RoofBack 20 0 0
create cube PorchFloor size 6 0.25 2.4 at 0 0.12 4.2
create cube PorchPostL size 0.22 2.6 0.22 at -2.8 1.3 5.2
create cube PorchPostR size 0.22 2.6 0.22 at 2.8 1.3 5.2
color BackWall 0.1473 0.0732 0.0272
color SideWallL 0.1473 0.0732 0.0272
color SideWallR 0.1473 0.0732 0.0272
color FrontWallL 0.1473 0.0732 0.0272
color FrontWallR 0.1473 0.0732 0.0272
color Lintel 0.1473 0.0732 0.0272
color RoofFront 0.0331 0.0220 0.0174
color RoofBack 0.0331 0.0220 0.0174
color PorchFloor 0.0732 0.0397 0.0196
color PorchPostL 0.1473 0.0732 0.0272
color PorchPostR 0.1473 0.0732 0.0272

# --- chimney (brick stack through the back slope + cap) ---
create cube Chimney size 0.6 2.0 0.6 at 2.5 5.0 -1.5
create cube ChimneyCap size 0.8 0.15 0.8 at 2.5 6.05 -1.5
color Chimney 0.1706 0.0331 0.0125
color ChimneyCap 0.0039 0.0039 0.0039

# --- window frames + shutters (windows are at x=+-2.7, y=2.4, z=3.16) ---
create cube FrameLTop size 1.64 0.12 0.06 at -2.7 3.06 3.18
create cube FrameLBottom size 1.64 0.12 0.06 at -2.7 1.74 3.18
create cube FrameLLeft size 0.12 1.2 0.06 at -3.46 2.4 3.18
create cube FrameLRight size 0.12 1.2 0.06 at -1.94 2.4 3.18
create cube SillL size 1.7 0.08 0.14 at -2.7 1.68 3.20
create cube ShutterL1 size 0.5 1.2 0.05 at -3.72 2.4 3.16
create cube ShutterL2 size 0.5 1.2 0.05 at -1.68 2.4 3.16
create cube FrameRTop size 1.64 0.12 0.06 at 2.7 3.06 3.18
create cube FrameRBottom size 1.64 0.12 0.06 at 2.7 1.74 3.18
create cube FrameRLeft size 0.12 1.2 0.06 at 1.94 2.4 3.18
create cube FrameRRight size 0.12 1.2 0.06 at 3.46 2.4 3.18
create cube SillR size 1.7 0.08 0.14 at 2.7 1.68 3.20
create cube ShutterR1 size 0.5 1.2 0.05 at 1.68 2.4 3.16
create cube ShutterR2 size 0.5 1.2 0.05 at 3.72 2.4 3.16
color FrameLTop 0.693 0.638 0.522
color FrameLBottom 0.693 0.638 0.522
color FrameLLeft 0.693 0.638 0.522
color FrameLRight 0.693 0.638 0.522
color SillL 0.693 0.638 0.522
color ShutterL1 0.0196 0.0507 0.0196
color ShutterL2 0.0196 0.0507 0.0196
color FrameRTop 0.693 0.638 0.522
color FrameRBottom 0.693 0.638 0.522
color FrameRLeft 0.693 0.638 0.522
color FrameRRight 0.693 0.638 0.522
color SillR 0.693 0.638 0.522
color ShutterR1 0.0196 0.0507 0.0196
color ShutterR2 0.0196 0.0507 0.0196

# --- door frame + ajar red door (gap is 2.8 wide, 2.6 tall, on +Z) ---
create cube JambL size 0.15 2.6 0.1 at -1.4 1.3 3.16
create cube JambR size 0.15 2.6 0.1 at 1.4 1.3 3.16
create cube DoorHeader size 3.1 0.15 0.1 at 0 2.67 3.16
create cube Door size 1.3 2.5 0.08 at -0.82 1.25 3.52
rotate Door 0 35 0
color JambL 0.693 0.638 0.522
color JambR 0.693 0.638 0.522
color DoorHeader 0.693 0.638 0.522
color Door 0.2140 0.0125 0.0072

# --- porch railing (gap in the middle for the steps) ---
create cube RailL size 2.2 0.08 0.08 at -1.7 1.0 5.35
create cube RailR size 2.2 0.08 0.08 at 1.7 1.0 5.35
create cube BalusterL1 size 0.06 0.9 0.06 at -2.3 0.55 5.35
create cube BalusterL2 size 0.06 0.9 0.06 at -1.1 0.55 5.35
create cube BalusterR1 size 0.06 0.9 0.06 at 1.1 0.55 5.35
create cube BalusterR2 size 0.06 0.9 0.06 at 2.3 0.55 5.35
color RailL 0.693 0.638 0.522
color RailR 0.693 0.638 0.522
color BalusterL1 0.693 0.638 0.522
color BalusterL2 0.693 0.638 0.522
color BalusterR1 0.693 0.638 0.522
color BalusterR2 0.693 0.638 0.522

# --- porch steps ---
create cube StepA size 1.4 0.12 0.4 at 0 0.16 5.6
create cube StepB size 1.4 0.12 0.4 at 0 0.06 5.95
color StepA 0.0732 0.0397 0.0196
color StepB 0.0732 0.0397 0.0196

# --- corner trim (front corners), fascia, sign board ---
create cube CornerTrimL size 0.2 4.2 0.2 at -4.02 2.1 3.12
create cube CornerTrimR size 0.2 4.2 0.2 at 4.02 2.1 3.12
create cube Fascia size 9.2 0.3 0.08 at 0 4.25 3.39
rotate Fascia -20 0 0
create cube SignBoard size 2.2 0.5 0.08 at 0 3.1 3.2
color CornerTrimL 0.693 0.638 0.522
color CornerTrimR 0.693 0.638 0.522
color Fascia 0.693 0.638 0.522
color SignBoard 0.0732 0.0397 0.0196

export /home/hatch/workspace/zcorpse/models/shack.glb
