# ZCorpse tower v1 — Kilnz rebuild of the reference 5-story tower block.
# Footprint 8.0 x 9.5, 5 floors x 3.6 m, door on +Z. Colors are sRGB.
# Source reference: models/new-shack/shack-new.glb (rendered, measured,
# then rebuilt here — the GLB itself is never used in the game).
# Run: strip comments, pipe into kiln --headless --repl (mem20kilnz/engine).

# --- plinth + main shaft ---
create cube Plinth size 8.6 0.5 10.1 at 0 0.25 0
color Plinth 0.14 0.17 0.2
create cube Shaft size 8.0 18.0 9.5 at 0 9.5 0
color Shaft 0.08 0.32 0.33

# --- floor bands ---
create cube Band1 size 8.4 0.3 9.9 at 0 4.1 0
color Band1 0.66 0.96 0.85
create cube Band2 size 8.4 0.3 9.9 at 0 7.7 0
color Band2 0.66 0.96 0.85
create cube Band3 size 8.4 0.3 9.9 at 0 11.3 0
color Band3 0.66 0.96 0.85
create cube Band4 size 8.4 0.3 9.9 at 0 14.9 0
color Band4 0.66 0.96 0.85
create cube Band5 size 8.4 0.3 9.9 at 0 18.5 0
color Band5 0.66 0.96 0.85

# --- roof ---
create cube RoofSlab size 8.0 0.2 9.5 at 0 18.6 0
color RoofSlab 0.29 0.34 0.4
create cube ParapetF size 8.4 0.6 0.3 at 0 19.0 4.8
create cube ParapetB size 8.4 0.6 0.3 at 0 19.0 -4.8
create cube ParapetL size 0.3 0.6 9.9 at -4.05 19.0 0
create cube ParapetR size 0.3 0.6 9.9 at 4.05 19.0 0
color ParapetF 0.29 0.34 0.4
color ParapetB 0.29 0.34 0.4
color ParapetL 0.29 0.34 0.4
color ParapetR 0.29 0.34 0.4
create cube RoofBlock size 2.0 1.5 2.0 at 2.0 19.45 -2.0
color RoofBlock 0.14 0.17 0.2

# --- central bays ---
create cube BayFront size 1.6 18.0 0.15 at 0 9.5 4.8
color BayFront 0.07 0.33 0.44
create cube BayBack size 1.6 18.0 0.1 at 0 9.5 -4.78
color BayBack 0.02 0.09 0.11

# --- windows (dark recessed panels) ---
create cube WinF1F1 size 1.1 1.8 0.1 at -3.0 2.3 4.78
color WinF1F1 0.02 0.09 0.11
create cube WinF1B1 size 1.1 1.8 0.1 at -3.0 2.3 -4.78
color WinF1B1 0.02 0.09 0.11
create cube WinF1F2 size 1.1 1.8 0.1 at -1.7 2.3 4.78
color WinF1F2 0.02 0.09 0.11
create cube WinF1B2 size 1.1 1.8 0.1 at -1.7 2.3 -4.78
color WinF1B2 0.02 0.09 0.11
create cube WinF1F3 size 1.1 1.8 0.1 at 1.7 2.3 4.78
color WinF1F3 0.02 0.09 0.11
create cube WinF1B3 size 1.1 1.8 0.1 at 1.7 2.3 -4.78
color WinF1B3 0.02 0.09 0.11
create cube WinF1F4 size 1.1 1.8 0.1 at 3.0 2.3 4.78
color WinF1F4 0.02 0.09 0.11
create cube WinF1B4 size 1.1 1.8 0.1 at 3.0 2.3 -4.78
color WinF1B4 0.02 0.09 0.11
create cube WinF1R1 size 0.1 1.8 1.1 at 4.03 2.3 -3.0
color WinF1R1 0.02 0.09 0.11
create cube WinF1L1 size 0.1 1.8 1.1 at -4.03 2.3 -3.0
color WinF1L1 0.02 0.09 0.11
create cube WinF1R2 size 0.1 1.8 1.1 at 4.03 2.3 -1.7
color WinF1R2 0.02 0.09 0.11
create cube WinF1L2 size 0.1 1.8 1.1 at -4.03 2.3 -1.7
color WinF1L2 0.02 0.09 0.11
create cube WinF1R3 size 0.1 1.8 1.1 at 4.03 2.3 1.7
color WinF1R3 0.02 0.09 0.11
create cube WinF1L3 size 0.1 1.8 1.1 at -4.03 2.3 1.7
color WinF1L3 0.02 0.09 0.11
create cube WinF1R4 size 0.1 1.8 1.1 at 4.03 2.3 3.0
color WinF1R4 0.02 0.09 0.11
create cube WinF1L4 size 0.1 1.8 1.1 at -4.03 2.3 3.0
color WinF1L4 0.02 0.09 0.11
create cube WinF2F1 size 1.1 1.8 0.1 at -3.0 5.9 4.78
color WinF2F1 0.02 0.09 0.11
create cube WinF2B1 size 1.1 1.8 0.1 at -3.0 5.9 -4.78
color WinF2B1 0.02 0.09 0.11
create cube WinF2F2 size 1.1 1.8 0.1 at -1.7 5.9 4.78
color WinF2F2 0.02 0.09 0.11
create cube WinF2B2 size 1.1 1.8 0.1 at -1.7 5.9 -4.78
color WinF2B2 0.02 0.09 0.11
create cube WinF2F3 size 1.1 1.8 0.1 at 1.7 5.9 4.78
color WinF2F3 0.02 0.09 0.11
create cube WinF2B3 size 1.1 1.8 0.1 at 1.7 5.9 -4.78
color WinF2B3 0.02 0.09 0.11
create cube WinF2F4 size 1.1 1.8 0.1 at 3.0 5.9 4.78
color WinF2F4 0.02 0.09 0.11
create cube WinF2B4 size 1.1 1.8 0.1 at 3.0 5.9 -4.78
color WinF2B4 0.02 0.09 0.11
create cube WinF2R1 size 0.1 1.8 1.1 at 4.03 5.9 -3.0
color WinF2R1 0.02 0.09 0.11
create cube WinF2L1 size 0.1 1.8 1.1 at -4.03 5.9 -3.0
color WinF2L1 0.02 0.09 0.11
create cube WinF2R2 size 0.1 1.8 1.1 at 4.03 5.9 -1.7
color WinF2R2 0.02 0.09 0.11
create cube WinF2L2 size 0.1 1.8 1.1 at -4.03 5.9 -1.7
color WinF2L2 0.02 0.09 0.11
create cube WinF2R3 size 0.1 1.8 1.1 at 4.03 5.9 1.7
color WinF2R3 0.02 0.09 0.11
create cube WinF2L3 size 0.1 1.8 1.1 at -4.03 5.9 1.7
color WinF2L3 0.02 0.09 0.11
create cube WinF2R4 size 0.1 1.8 1.1 at 4.03 5.9 3.0
color WinF2R4 0.02 0.09 0.11
create cube WinF2L4 size 0.1 1.8 1.1 at -4.03 5.9 3.0
color WinF2L4 0.02 0.09 0.11
create cube WinF3F1 size 1.1 1.8 0.1 at -3.0 9.5 4.78
color WinF3F1 0.02 0.09 0.11
create cube WinF3B1 size 1.1 1.8 0.1 at -3.0 9.5 -4.78
color WinF3B1 0.02 0.09 0.11
create cube WinF3F2 size 1.1 1.8 0.1 at -1.7 9.5 4.78
color WinF3F2 0.02 0.09 0.11
create cube WinF3B2 size 1.1 1.8 0.1 at -1.7 9.5 -4.78
color WinF3B2 0.02 0.09 0.11
create cube WinF3F3 size 1.1 1.8 0.1 at 1.7 9.5 4.78
color WinF3F3 0.02 0.09 0.11
create cube WinF3B3 size 1.1 1.8 0.1 at 1.7 9.5 -4.78
color WinF3B3 0.02 0.09 0.11
create cube WinF3F4 size 1.1 1.8 0.1 at 3.0 9.5 4.78
color WinF3F4 0.02 0.09 0.11
create cube WinF3B4 size 1.1 1.8 0.1 at 3.0 9.5 -4.78
color WinF3B4 0.02 0.09 0.11
create cube WinF3R1 size 0.1 1.8 1.1 at 4.03 9.5 -3.0
color WinF3R1 0.02 0.09 0.11
create cube WinF3L1 size 0.1 1.8 1.1 at -4.03 9.5 -3.0
color WinF3L1 0.02 0.09 0.11
create cube WinF3R2 size 0.1 1.8 1.1 at 4.03 9.5 -1.7
color WinF3R2 0.02 0.09 0.11
create cube WinF3L2 size 0.1 1.8 1.1 at -4.03 9.5 -1.7
color WinF3L2 0.02 0.09 0.11
create cube WinF3R3 size 0.1 1.8 1.1 at 4.03 9.5 1.7
color WinF3R3 0.02 0.09 0.11
create cube WinF3L3 size 0.1 1.8 1.1 at -4.03 9.5 1.7
color WinF3L3 0.02 0.09 0.11
create cube WinF3R4 size 0.1 1.8 1.1 at 4.03 9.5 3.0
color WinF3R4 0.02 0.09 0.11
create cube WinF3L4 size 0.1 1.8 1.1 at -4.03 9.5 3.0
color WinF3L4 0.02 0.09 0.11
create cube WinF4F1 size 1.1 1.8 0.1 at -3.0 13.100000000000001 4.78
color WinF4F1 0.02 0.09 0.11
create cube WinF4B1 size 1.1 1.8 0.1 at -3.0 13.100000000000001 -4.78
color WinF4B1 0.02 0.09 0.11
create cube WinF4F2 size 1.1 1.8 0.1 at -1.7 13.100000000000001 4.78
color WinF4F2 0.02 0.09 0.11
create cube WinF4B2 size 1.1 1.8 0.1 at -1.7 13.100000000000001 -4.78
color WinF4B2 0.02 0.09 0.11
create cube WinF4F3 size 1.1 1.8 0.1 at 1.7 13.100000000000001 4.78
color WinF4F3 0.02 0.09 0.11
create cube WinF4B3 size 1.1 1.8 0.1 at 1.7 13.100000000000001 -4.78
color WinF4B3 0.02 0.09 0.11
create cube WinF4F4 size 1.1 1.8 0.1 at 3.0 13.100000000000001 4.78
color WinF4F4 0.02 0.09 0.11
create cube WinF4B4 size 1.1 1.8 0.1 at 3.0 13.100000000000001 -4.78
color WinF4B4 0.02 0.09 0.11
create cube WinF4R1 size 0.1 1.8 1.1 at 4.03 13.100000000000001 -3.0
color WinF4R1 0.02 0.09 0.11
create cube WinF4L1 size 0.1 1.8 1.1 at -4.03 13.100000000000001 -3.0
color WinF4L1 0.02 0.09 0.11
create cube WinF4R2 size 0.1 1.8 1.1 at 4.03 13.100000000000001 -1.7
color WinF4R2 0.02 0.09 0.11
create cube WinF4L2 size 0.1 1.8 1.1 at -4.03 13.100000000000001 -1.7
color WinF4L2 0.02 0.09 0.11
create cube WinF4R3 size 0.1 1.8 1.1 at 4.03 13.100000000000001 1.7
color WinF4R3 0.02 0.09 0.11
create cube WinF4L3 size 0.1 1.8 1.1 at -4.03 13.100000000000001 1.7
color WinF4L3 0.02 0.09 0.11
create cube WinF4R4 size 0.1 1.8 1.1 at 4.03 13.100000000000001 3.0
color WinF4R4 0.02 0.09 0.11
create cube WinF4L4 size 0.1 1.8 1.1 at -4.03 13.100000000000001 3.0
color WinF4L4 0.02 0.09 0.11
create cube WinF5F1 size 1.1 1.8 0.1 at -3.0 16.7 4.78
color WinF5F1 0.02 0.09 0.11
create cube WinF5B1 size 1.1 1.8 0.1 at -3.0 16.7 -4.78
color WinF5B1 0.02 0.09 0.11
create cube WinF5F2 size 1.1 1.8 0.1 at -1.7 16.7 4.78
color WinF5F2 0.02 0.09 0.11
create cube WinF5B2 size 1.1 1.8 0.1 at -1.7 16.7 -4.78
color WinF5B2 0.02 0.09 0.11
create cube WinF5F3 size 1.1 1.8 0.1 at 1.7 16.7 4.78
color WinF5F3 0.02 0.09 0.11
create cube WinF5B3 size 1.1 1.8 0.1 at 1.7 16.7 -4.78
color WinF5B3 0.02 0.09 0.11
create cube WinF5F4 size 1.1 1.8 0.1 at 3.0 16.7 4.78
color WinF5F4 0.02 0.09 0.11
create cube WinF5B4 size 1.1 1.8 0.1 at 3.0 16.7 -4.78
color WinF5B4 0.02 0.09 0.11
create cube WinF5R1 size 0.1 1.8 1.1 at 4.03 16.7 -3.0
color WinF5R1 0.02 0.09 0.11
create cube WinF5L1 size 0.1 1.8 1.1 at -4.03 16.7 -3.0
color WinF5L1 0.02 0.09 0.11
create cube WinF5R2 size 0.1 1.8 1.1 at 4.03 16.7 -1.7
color WinF5R2 0.02 0.09 0.11
create cube WinF5L2 size 0.1 1.8 1.1 at -4.03 16.7 -1.7
color WinF5L2 0.02 0.09 0.11
create cube WinF5R3 size 0.1 1.8 1.1 at 4.03 16.7 1.7
color WinF5R3 0.02 0.09 0.11
create cube WinF5L3 size 0.1 1.8 1.1 at -4.03 16.7 1.7
color WinF5L3 0.02 0.09 0.11
create cube WinF5R4 size 0.1 1.8 1.1 at 4.03 16.7 3.0
color WinF5R4 0.02 0.09 0.11
create cube WinF5L4 size 0.1 1.8 1.1 at -4.03 16.7 3.0
color WinF5L4 0.02 0.09 0.11

# --- door (+Z face, ground floor) ---
create cube DoorJambL size 0.15 2.6 0.1 at -0.85 1.8 4.82
create cube DoorJambR size 0.15 2.6 0.1 at 0.85 1.8 4.82
create cube DoorHeader size 1.85 0.15 0.1 at 0 3.15 4.82
color DoorJambL 0.66 0.96 0.85
color DoorJambR 0.66 0.96 0.85
color DoorHeader 0.66 0.96 0.85
create cube Door size 1.5 2.6 0.08 at 0 1.8 4.8
color Door 0.09 0.31 0.23
create cube DoorStep size 2.2 0.2 0.7 at 0 0.1 5.3
color DoorStep 0.14 0.17 0.2

export /home/hatch/workspace/zcorpse/models/tower.glb
