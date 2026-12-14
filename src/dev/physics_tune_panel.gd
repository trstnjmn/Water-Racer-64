class_name PhysicsTunePanel
extends Window
## Eigenes Debug-Fenster (F4) zum Live-Tuning aller Physik-Parameter.
## Nur im Debug-Build verfügbar; Werte landen in einer versionierten JSON.

const PARAMS: Array[Dictionary] = [
	{"path": "jetski/roll_stiffness", "label": "Roll-Steifigkeit", "min": 100.0, "max": 2000.0, "step": 10.0, "src": "jetski", "prop": "roll_stiffness", "desc": "Steifigkeit der Roll-Neigung beim Lenken.", "default": 840.0},
	{"path": "jetski/roll_damping", "label": "Roll-Dämpfung", "min": 20.0, "max": 600.0, "step": 5.0, "src": "jetski", "prop": "roll_damping", "desc": "Dämpft Roll-Schwingungen auf dem Wasser.", "default": 312.0},
	{"path": "jetski/max_roll_torque", "label": "Max Roll-Torque", "min": 100.0, "max": 2500.0, "step": 25.0, "src": "jetski", "prop": "max_roll_torque", "desc": "Obergrenze des Rollmoments.", "default": 900.0},
	{"path": "jetski/max_roll_angle", "label": "Max Roll-Winkel", "min": 0.05, "max": 0.9, "step": 0.01, "src": "jetski", "prop": "max_roll_angle", "desc": "Maximaler Rollwinkel beim Lenken.", "default": 0.4},
	{"path": "jetski/water_pitch_level_stiffness", "label": "Pitch-Level Steifigkeit", "min": 20.0, "max": 800.0, "step": 10.0, "src": "jetski", "prop": "water_pitch_level_stiffness", "desc": "Rückführung der Nase auf waagerecht, wenn nicht gelehnt wird.", "default": 260.0},
	{"path": "jetski/water_pitch_level_damping", "label": "Pitch-Level Dämpfung", "min": 10.0, "max": 600.0, "step": 5.0, "src": "jetski", "prop": "water_pitch_level_damping", "desc": "Dämpft das Hoch-/Runterwackeln der Nase.", "default": 120.0},
	{"path": "jetski/max_water_pitch_level_torque", "label": "Max Pitch-Level Torque", "min": 50.0, "max": 1600.0, "step": 25.0, "src": "jetski", "prop": "max_water_pitch_level_torque", "desc": "Obergrenze der passiven Pitch-Korrektur.", "default": 520.0},
	{"path": "jetski/water_pitch_stiffness", "label": "Lean-Pitch Steifigkeit", "min": 20.0, "max": 800.0, "step": 10.0, "src": "jetski", "prop": "water_pitch_stiffness", "desc": "Steifigkeit der Lean-Pitch-Regelung.", "default": 220.0},
	{"path": "jetski/water_pitch_rate", "label": "Lean-Pitch Rate", "min": 0.1, "max": 4.0, "step": 0.05, "src": "jetski", "prop": "water_pitch_rate", "desc": "Pitch-Rate beim Vor-/Zurücklehnen.", "default": 1.1},
	{"path": "jetski/adhesion_damping", "label": "Surface-Adhesion", "min": 0.0, "max": 25.0, "step": 0.25, "src": "jetski", "prop": "adhesion_damping", "desc": "Zieht die Vertikalgeschwindigkeit auf die Wellenbewegung.", "default": 5.0},
	{"path": "jetski/adhesion_max_accel", "label": "Adhesion Max Accel", "min": 0.0, "max": 100.0, "step": 1.0, "src": "jetski", "prop": "adhesion_max_accel", "desc": "Maximale Beschleunigung dieser Wasserhaftung.", "default": 30.0},
	{"path": "jetski/landing_submerge_factor", "label": "Landungs-Tauchfaktor", "min": 0.0, "max": 0.4, "step": 0.005, "src": "jetski", "prop": "landing_submerge_factor", "desc": "Wie tief eine harte Landung eintaucht.", "default": 0.05},
	{"path": "jetski/landing_vertical_damping", "label": "Landungs-Dämpfung", "min": 0.0, "max": 2500.0, "step": 25.0, "src": "jetski", "prop": "landing_vertical_damping", "desc": "Dämpft die Vertikalbewegung beim Aufprall.", "default": 900.0},
	{"path": "jetski/landing_spin_damp", "label": "Landungs-Spin-Dämpfung", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "landing_spin_damp", "desc": "Reduziert die Rotation bei der Landung.", "default": 0.65},
	{"path": "jetski/submerge_recovery_depth", "label": "Recovery-Tiefe", "min": 0.05, "max": 2.0, "step": 0.05, "src": "jetski", "prop": "submerge_recovery_depth", "desc": "Tiefe, ab der die Auftreib-Korrektur greift.", "default": 0.35},
	{"path": "jetski/submerge_recovery_delay", "label": "Recovery-Verzögerung", "min": 0.0, "max": 1.5, "step": 0.05, "src": "jetski", "prop": "submerge_recovery_delay", "desc": "Wartezeit, bevor korrigiert wird.", "default": 0.25},
	{"path": "jetski/submerge_recovery_accel", "label": "Recovery-Auftrieb", "min": 0.0, "max": 40.0, "step": 0.5, "src": "jetski", "prop": "submerge_recovery_accel", "desc": "Stärke der Auftreib-Korrektur.", "default": 11.0},
	{"path": "jetski/self_right_stiffness", "label": "Self-Right Steifigkeit", "min": 50.0, "max": 1500.0, "step": 25.0, "src": "jetski", "prop": "self_right_stiffness", "desc": "Steifigkeit der Aufrichte-Bewegung.", "default": 552.0},
	{"path": "jetski/self_right_damping", "label": "Self-Right Dämpfung", "min": 20.0, "max": 800.0, "step": 10.0, "src": "jetski", "prop": "self_right_damping", "desc": "Dämpft das Aufrichten.", "default": 228.0},
	{"path": "jetski/flip_impulse", "label": "Flip-Impuls", "min": 0.0, "max": 12.0, "step": 0.1, "src": "jetski", "prop": "flip_impulse", "desc": "Grundimpuls, der den Flip vorwärts trägt.", "default": 3.5},
	{"path": "jetski/flip_forward_boost", "label": "Flip-Vorwärts", "min": 0.0, "max": 12.0, "step": 0.1, "src": "jetski", "prop": "flip_forward_boost", "desc": "Zusätzlicher Vorwärtsschub beim Vorwärtsflip.", "default": 3.0},
	{"path": "jetski/flip_up_fraction", "label": "Flip-Höhenanteil", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "flip_up_fraction", "desc": "Höhenanteil des Flip-Impulses.", "default": 0.35},
	{"path": "jetski_probe/buoyancy_force", "label": "Jetski Auftrieb", "min": 200.0, "max": 5000.0, "step": 25.0, "src": "jetski_probe", "prop": "buoyancy_force", "desc": "Auftriebskraft pro Kontaktpunkt.", "default": 1725.0},
	{"path": "jetski_probe/vertical_damping", "label": "Jetski Vertikal-Dämpfung", "min": 20.0, "max": 2500.0, "step": 10.0, "src": "jetski_probe", "prop": "vertical_damping", "desc": "Dämpft das vertikale Federn auf den Wellen.", "default": 713.0},
	{"path": "jetski_probe/angular_drag", "label": "Jetski Angular-Drag", "min": 0.0, "max": 400.0, "step": 5.0, "src": "jetski_probe", "prop": "angular_drag", "desc": "Dämpft Rotation und Wackeln des Rumpfes.", "default": 114.0},
	{"path": "jetski_probe/linear_drag", "label": "Jetski Linear-Drag", "min": 0.0, "max": 200.0, "step": 5.0, "src": "jetski_probe", "prop": "linear_drag", "desc": "Widerstand gegen horizontale Bewegung im Wasser.", "default": 25.0},
	{"path": "jetski_probe/normal_influence", "label": "Jetski Normal-Einfluss", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski_probe", "prop": "normal_influence", "desc": "Wie stark die Wellenneigung den Auftrieb kippt.", "default": 0.2},
	{"path": "jetski_probe/wave_follow", "label": "Jetski Wellen-Follow", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski_probe", "prop": "wave_follow", "desc": "Wie stark die Proben der Wellenhöhe folgen.", "default": 1.0},
	{"path": "jetski_probe/max_submersion_depth", "label": "Jetski Max-Eintauchung", "min": 0.1, "max": 2.5, "step": 0.05, "src": "jetski_probe", "prop": "max_submersion_depth", "desc": "Eintauchtiefe, bei der der volle Auftrieb greift.", "default": 0.8},
	{"path": "ball/water_drag", "label": "Ball Wasser-Drag", "min": 0.0, "max": 8.0, "step": 0.05, "src": "ball", "prop": "water_drag", "desc": "Bewegungswiderstand des Balls auf dem Wasser.", "default": 0.8},
	{"path": "ball/deep_water_lift", "label": "Ball Tiefen-Auftrieb", "min": 0.0, "max": 25.0, "step": 0.25, "src": "ball", "prop": "deep_water_lift", "desc": "Zusätzlicher Auftrieb, wenn der Ball tief unter Wasser ist.", "default": 6.0},
	{"path": "ball/upright_stiffness", "label": "Ball Aufrichte-Steifigkeit", "min": 0.0, "max": 200.0, "step": 2.0, "src": "ball", "prop": "upright_stiffness", "desc": "Richtet den Ball nach oben aus.", "default": 55.0},
	{"path": "ball/upright_damping", "label": "Ball Aufrichte-Dämpfung", "min": 0.0, "max": 100.0, "step": 1.0, "src": "ball", "prop": "upright_damping", "desc": "Dämpft die Ausrichtung des Balls.", "default": 16.0},
	{"path": "ball/max_upright_torque", "label": "Ball Max Torque", "min": 0.0, "max": 200.0, "step": 2.0, "src": "ball", "prop": "max_upright_torque", "desc": "Obergrenze des Ball-Ausrichtungsmoments.", "default": 40.0},
	{"path": "ball/max_speed", "label": "Ball Max-Speed", "min": 5.0, "max": 80.0, "step": 1.0, "src": "ball", "prop": "max_speed", "desc": "Tempo-Obergrenze des Balls.", "default": 32.0},
	{"path": "ball_probe/buoyancy_force", "label": "Ball Auftrieb", "min": 0.0, "max": 12.0, "step": 0.1, "src": "ball_probe", "prop": "buoyancy_force", "desc": "Auftriebskraft pro Kontaktpunkt.", "default": 3.2},
	{"path": "ball_probe/vertical_damping", "label": "Ball Vertikal-Dämpfung", "min": 0.0, "max": 12.0, "step": 0.05, "src": "ball_probe", "prop": "vertical_damping", "desc": "Dämpft das vertikale Federn auf den Wellen.", "default": 1.4},
	{"path": "ball_probe/linear_drag", "label": "Ball Linear-Drag", "min": 0.0, "max": 3.0, "step": 0.01, "src": "ball_probe", "prop": "linear_drag", "desc": "Widerstand gegen horizontale Bewegung im Wasser.", "default": 0.08},
	{"path": "ball_probe/angular_drag", "label": "Ball Angular-Drag", "min": 0.0, "max": 12.0, "step": 0.05, "src": "ball_probe", "prop": "angular_drag", "desc": "Dämpft Rotation und Wackeln des Rumpfes.", "default": 1.5},
	{"path": "ball_probe/normal_influence", "label": "Ball Normal-Einfluss", "min": 0.0, "max": 1.0, "step": 0.01, "src": "ball_probe", "prop": "normal_influence", "desc": "Wie stark die Wellenneigung den Auftrieb kippt.", "default": 0.1},
	{"path": "ball_probe/wave_follow", "label": "Ball Wellen-Follow", "min": 0.0, "max": 1.0, "step": 0.01, "src": "ball_probe", "prop": "wave_follow", "desc": "Wie stark die Proben der Wellenhöhe folgen.", "default": 0.35},
	{"path": "ball_probe/max_submersion_depth", "label": "Ball Max-Eintauchung", "min": 0.1, "max": 2.5, "step": 0.05, "src": "ball_probe", "prop": "max_submersion_depth", "desc": "Eintauchtiefe, bei der der volle Auftrieb greift.", "default": 0.65},
	{"path": "jetski/thrust_force", "label": "Schubkraft", "min": 500.0, "max": 8000.0, "step": 50.0, "src": "jetski", "prop": "thrust_force", "desc": "Vorwärtsschub des Motors auf dem Wasser.", "default": 3600.0},
	{"path": "jetski/reverse_thrust_force", "label": "Rückwärts-Schub", "min": 0.0, "max": 4000.0, "step": 50.0, "src": "jetski", "prop": "reverse_thrust_force", "desc": "Rückwärts- und Bremskraft.", "default": 1500.0},
	{"path": "jetski/boost_force", "label": "Boost-Schub", "min": 200.0, "max": 6000.0, "step": 50.0, "src": "jetski", "prop": "boost_force", "desc": "Zusätzlicher Schub beim Boost.", "default": 1800.0},
	{"path": "jetski/water_drag", "label": "Wasser-Widerstand", "min": 0.0, "max": 400.0, "step": 5.0, "src": "jetski", "prop": "water_drag", "desc": "Geschwindigkeitsabhängiger Widerstand im Jetski-Wasser.", "default": 120.0},
	{"path": "jetski/throttle_max_speed", "label": "Max Geschwindigkeit", "min": 2.0, "max": 35.0, "step": 0.1, "src": "jetski", "prop": "throttle_max_speed", "desc": "Höchste Geschwindigkeit ohne Boost.", "default": 14.1},
	{"path": "jetski/throttle_fade_range", "label": "Speed-Fade Bereich", "min": 0.5, "max": 12.0, "step": 0.1, "src": "jetski", "prop": "throttle_fade_range", "desc": "Bereich vor dem Limit, in dem der Schub sanft nachlässt.", "default": 3.0},
	{"path": "jetski/boost_max_speed", "label": "Boost Max-Speed", "min": 5.0, "max": 45.0, "step": 0.5, "src": "jetski", "prop": "boost_max_speed", "desc": "Höchste Geschwindigkeit mit Boost.", "default": 23.0},
	{"path": "jetski/boost_fade_range", "label": "Boost-Fade Bereich", "min": 0.5, "max": 12.0, "step": 0.1, "src": "jetski", "prop": "boost_fade_range", "desc": "Bereich vor dem Boost-Limit, in dem der Schub nachlässt.", "default": 3.0},
	{"path": "jetski/boost_drag_scale", "label": "Boost-Drag-Skala", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "boost_drag_scale", "desc": "Wie stark Boost den Wasserwiderstand reduziert.", "default": 0.45},
	{"path": "jetski/boost_probe_drag_scale", "label": "Boost-Probe-Drag", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "boost_probe_drag_scale", "desc": "Wie stark Boost die Proben-Dämpfung reduziert.", "default": 0.35},
	{"path": "jetski/lateral_grip", "label": "Seiten-Grip", "min": 0.0, "max": 3000.0, "step": 25.0, "src": "jetski", "prop": "lateral_grip", "desc": "Haftung gegen seitliches Wegdriften in Kurven.", "default": 1100.0},
	{"path": "jetski/max_yaw_rate", "label": "Max Yaw-Rate", "min": 0.5, "max": 8.0, "step": 0.1, "src": "jetski", "prop": "max_yaw_rate", "desc": "Maximale Drehgeschwindigkeit um die Hochachse.", "default": 2.4},
	{"path": "jetski/yaw_stiffness", "label": "Yaw-Steifigkeit", "min": 50.0, "max": 2000.0, "step": 10.0, "src": "jetski", "prop": "yaw_stiffness", "desc": "Wie schnell die Lenkung die Ziel-Drehrate erreicht.", "default": 520.0},
	{"path": "jetski/max_yaw_torque", "label": "Max Yaw-Torque", "min": 100.0, "max": 6000.0, "step": 50.0, "src": "jetski", "prop": "max_yaw_torque", "desc": "Obergrenze des Lenkmoments.", "default": 2200.0},
	{"path": "jetski/powerslide_yaw_rate", "label": "Powerslide Yaw", "min": 1.0, "max": 12.0, "step": 0.1, "src": "jetski", "prop": "powerslide_yaw_rate", "desc": "Yaw-Rate beim Powerslide.", "default": 5.2},
	{"path": "jetski/powerslide_speed_bleed", "label": "Powerslide Speed-Verlust", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "powerslide_speed_bleed", "desc": "Tempo-Verlust beim Powerslide.", "default": 0.35},
	{"path": "jetski/steer_low_speed_authority", "label": "Lenk-Authority langsam", "min": 0.2, "max": 2.0, "step": 0.05, "src": "jetski", "prop": "steer_low_speed_authority", "desc": "Lenkautorität bei niedriger Geschwindigkeit.", "default": 1.0},
	{"path": "jetski/steer_high_speed_authority", "label": "Lenk-Authority schnell", "min": 0.2, "max": 2.0, "step": 0.05, "src": "jetski", "prop": "steer_high_speed_authority", "desc": "Lenkautorität bei hoher Geschwindigkeit.", "default": 0.55},
	{"path": "jetski/jump_speed", "label": "Sprungkraft", "min": 1.0, "max": 18.0, "step": 0.1, "src": "jetski", "prop": "jump_speed", "desc": "Startimpuls des Sprungs.", "default": 6.5},
	{"path": "jetski/jump_hold_sec", "label": "Sprung-Hold", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "jump_hold_sec", "desc": "Dauer des zusätzlichen Halte-Schubs nach dem Absprung.", "default": 0.2},
	{"path": "jetski/jump_hold_force", "label": "Sprung-Hold-Kraft", "min": 0.0, "max": 80.0, "step": 1.0, "src": "jetski", "prop": "jump_hold_force", "desc": "Zusätzliche Kraft während des Halte-Schubs.", "default": 22.0},
	{"path": "jetski/boost_capacity_sec", "label": "Boost-Kapazität", "min": 0.5, "max": 10.0, "step": 0.1, "src": "jetski", "prop": "boost_capacity_sec", "desc": "Boost-Tankgröße in Sekunden Volllast.", "default": 3.0},
	{"path": "jetski/air_jump_impulse", "label": "Air-Jump Impuls", "min": 0.0, "max": 20.0, "step": 0.1, "src": "jetski", "prop": "air_jump_impulse", "desc": "Zusätzlicher Sprung in der Luft.", "default": 5.8},
	{"path": "jetski/air_jump_forward_impulse", "label": "Air-Jump Vorwärts", "min": 0.0, "max": 12.0, "step": 0.1, "src": "jetski", "prop": "air_jump_forward_impulse", "desc": "Vorwärtsanteil des Luftsprungs.", "default": 1.2},
	{"path": "jetski/flip_duration", "label": "Flip-Dauer", "min": 0.2, "max": 2.5, "step": 0.02, "src": "jetski", "prop": "flip_duration", "desc": "Dauer einer vollständigen Drehung.", "default": 0.72},
	{"path": "jetski/flip_stiffness", "label": "Flip-Steifigkeit", "min": 100.0, "max": 4000.0, "step": 25.0, "src": "jetski", "prop": "flip_stiffness", "desc": "Reglersteifigkeit der Flip-Rotation.", "default": 1200.0},
	{"path": "jetski/flip_max_torque", "label": "Flip Max-Torque", "min": 500.0, "max": 12000.0, "step": 100.0, "src": "jetski", "prop": "flip_max_torque", "desc": "Maximales Drehmoment beim Flip.", "default": 5000.0},

	{"path": "jetski/reverse_steer_speed_threshold", "label": "Reverse-Lenk Schwelle", "min": 0.0, "max": 4.0, "step": 0.05, "src": "jetski", "prop": "reverse_steer_speed_threshold", "desc": "Tempo, ab dem die Lenkung beim Rückwärtsfahren invertiert.", "default": 0.5},
	{"path": "jetski/powerslide_grip_scale", "label": "Powerslide Grip-Skala", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "powerslide_grip_scale", "desc": "Grip-Reduktion beim Powerslide.", "default": 0.1},
	{"path": "jetski/jump_cooldown_sec", "label": "Sprung-Cooldown", "min": 0.0, "max": 2.0, "step": 0.01, "src": "jetski", "prop": "jump_cooldown_sec", "desc": "Mindestabstand zwischen zwei Sprüngen.", "default": 0.25},
	{"path": "jetski/kickoff_boost_percent", "label": "Kickoff-Boost %", "min": 0.0, "max": 100.0, "step": 1.0, "src": "jetski", "prop": "kickoff_boost_percent", "desc": "Boost-Füllstand beim Anstoß.", "default": 33.0},
	{"path": "jetski/air_jump_max_charges", "label": "Air-Jump Charges", "min": 1.0, "max": 5.0, "step": 1.0, "src": "jetski", "prop": "air_jump_max_charges", "desc": "Anzahl verfügbarer Luftsprünge.", "default": 2.0},
	{"path": "jetski/air_jump_recharge_sec", "label": "Air-Jump Aufladung", "min": 0.0, "max": 3.0, "step": 0.05, "src": "jetski", "prop": "air_jump_recharge_sec", "desc": "Zeit bis zur Aufladung eines Luftsprungs.", "default": 0.5},
	{"path": "jetski/air_jump_cooldown_sec", "label": "Air-Jump Cooldown", "min": 0.0, "max": 2.0, "step": 0.01, "src": "jetski", "prop": "air_jump_cooldown_sec", "desc": "Mindestabstand zwischen Luftsprüngen.", "default": 0.15},
	{"path": "jetski/crest_height_threshold", "label": "Kamm-Höhe Schwelle", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "crest_height_threshold", "desc": "Wellenhöhe, die einen Double-Jump erlaubt.", "default": 0.12},
	{"path": "jetski/air_max_pitch_rate", "label": "Air Pitch-Rate", "min": 0.5, "max": 10.0, "step": 0.1, "src": "jetski", "prop": "air_max_pitch_rate", "desc": "Maximale Nick-Rate in der Luft.", "default": 3.0},
	{"path": "jetski/air_max_yaw_rate", "label": "Air Yaw-Rate", "min": 0.5, "max": 10.0, "step": 0.1, "src": "jetski", "prop": "air_max_yaw_rate", "desc": "Maximale Drehrate in der Luft.", "default": 3.0},
	{"path": "jetski/air_max_roll_rate", "label": "Air Roll-Rate", "min": 0.5, "max": 12.0, "step": 0.1, "src": "jetski", "prop": "air_max_roll_rate", "desc": "Maximale Roll-Rate in der Luft.", "default": 5.5},
	{"path": "jetski/air_rate_stiffness", "label": "Air Rate-Steifigkeit", "min": 1.0, "max": 80.0, "step": 0.5, "src": "jetski", "prop": "air_rate_stiffness", "desc": "Wie schnell die Luftsteuerung die Zielrate erreicht.", "default": 20.0},
	{"path": "jetski/air_inertia_scale", "label": "Air Inertia", "min": 1.0, "max": 60.0, "step": 0.5, "src": "jetski", "prop": "air_inertia_scale", "desc": "Simulierte Trägheit der Luftsteuerung.", "default": 12.0},
	{"path": "jetski/flip_window", "label": "Flip-Fenster", "min": 0.1, "max": 4.0, "step": 0.05, "src": "jetski", "prop": "flip_window", "desc": "Zeitfenster nach dem Sprung, in dem ein Flip startet.", "default": 1.3},
	{"path": "jetski/flip_input_threshold", "label": "Flip-Input Schwelle", "min": 0.05, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "flip_input_threshold", "desc": "Mindest-Stockausschlag für einen Flip.", "default": 0.25},
	{"path": "jetski/flip_angle_gain", "label": "Flip-Winkel-Gain", "min": 1.0, "max": 20.0, "step": 0.25, "src": "jetski", "prop": "flip_angle_gain", "desc": "Wie schnell die Rotation auf die Zielrate reagiert.", "default": 6.0},
	{"path": "jetski/flip_completion_ratio", "label": "Flip Abschluss-Anteil", "min": 0.5, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "flip_completion_ratio", "desc": "Drehungsanteil, ab dem levelnd korrigiert wird.", "default": 1.0},
	{"path": "jetski/flip_cancel_threshold", "label": "Flip-Abbruch Schwelle", "min": 0.1, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "flip_cancel_threshold", "desc": "Gegenstock-Schwelle zum Abbrechen des Flips.", "default": 0.55},
	{"path": "jetski/flip_level_stiffness", "label": "Flip-Level Steifigkeit", "min": 100.0, "max": 6000.0, "step": 50.0, "src": "jetski", "prop": "flip_level_stiffness", "desc": "Steifigkeit der Level-Korrektur am Ende des Flips.", "default": 2500.0},
	{"path": "jetski/flip_level_damping", "label": "Flip-Level Dämpfung", "min": 20.0, "max": 2000.0, "step": 25.0, "src": "jetski", "prop": "flip_level_damping", "desc": "Dämpfung der Level-Korrektur.", "default": 500.0},
	{"path": "jetski/flip_level_threshold", "label": "Flip-Level Schwelle", "min": 0.01, "max": 0.5, "step": 0.01, "src": "jetski", "prop": "flip_level_threshold", "desc": "Restwinkel, ab dem der Flip als beendet gilt.", "default": 0.05},
	{"path": "jetski/flip_level_rate_threshold", "label": "Flip-Level Rate", "min": 0.1, "max": 3.0, "step": 0.05, "src": "jetski", "prop": "flip_level_rate_threshold", "desc": "Restrotationsrate, ab der der Flip endet.", "default": 0.6},
	{"path": "jetski/adhesion_min_water_contact", "label": "Adhesion Min-Kontakt", "min": 0.0, "max": 0.5, "step": 0.01, "src": "jetski", "prop": "adhesion_min_water_contact", "desc": "Mindestwasserberührung, damit Haftung greift.", "default": 0.05},
	{"path": "jetski/wave_velocity_step", "label": "Wellen-Velocity Step", "min": 0.005, "max": 0.1, "step": 0.005, "src": "jetski", "prop": "wave_velocity_step", "desc": "Zeitfenster zur Schätzung der Wellen-Vertikalgeschwindigkeit.", "default": 0.02},
	{"path": "jetski/surface_contact_threshold", "label": "Kontakt-Schwelle", "min": 0.1, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "surface_contact_threshold", "desc": "Ausrichtung, ab der ein Kontakt als Bauchkontakt zählt.", "default": 0.65},
	{"path": "jetski/surface_contact_grace_sec", "label": "Kontakt-Grace", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "surface_contact_grace_sec", "desc": "Nachlaufzeit eines Kontakts nach dem Verlassen.", "default": 0.12},
	{"path": "jetski/hard_landing_speed", "label": "Harte-Landung Schwelle", "min": 0.0, "max": 20.0, "step": 0.25, "src": "jetski", "prop": "hard_landing_speed", "desc": "Sinkgeschwindigkeit, ab der eine Landung als hart gilt.", "default": 5.0},
	{"path": "jetski/landing_min_airborne_sec", "label": "Min Luftzeit", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "landing_min_airborne_sec", "desc": "Mindestluftzeit, damit eine Landung gezählt wird.", "default": 0.15},
	{"path": "jetski/landing_rebound_factor", "label": "Landungs-Rebound", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "landing_rebound_factor", "desc": "Zusätzlicher Rückprall nach dem Eintauchen.", "default": 0.0},
	{"path": "jetski/landing_rebound_delay", "label": "Rebound-Verzögerung", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "landing_rebound_delay", "desc": "Verzögerung des Rückprall-Impulses.", "default": 0.1},
	{"path": "jetski/capsized_up_threshold", "label": "Umkipp-Schwelle", "min": -1.0, "max": 0.5, "step": 0.05, "src": "jetski", "prop": "capsized_up_threshold", "desc": "Höhenwert, ab dem der Jetski als umgekippt gilt.", "default": -0.2},
	{"path": "jetski/self_right_kick_impulse", "label": "Self-Right Kick", "min": 0.0, "max": 200.0, "step": 5.0, "src": "jetski", "prop": "self_right_kick_impulse", "desc": "Zusätzlicher Drehimpuls beim Aufrichten.", "default": 40.0},
	{"path": "jetski/self_right_min_water_contact", "label": "Self-Right Min-Kontakt", "min": 0.0, "max": 0.5, "step": 0.01, "src": "jetski", "prop": "self_right_min_water_contact", "desc": "Mindestwasserberührung für das Aufrichten.", "default": 0.08},
	{"path": "jetski/bow_wave_min_speed", "label": "Bugwelle Min-Speed", "min": 0.0, "max": 20.0, "step": 0.5, "src": "jetski", "prop": "bow_wave_min_speed", "desc": "Geschwindigkeit, ab der die Bugwelle entsteht.", "default": 5.0},
	{"path": "jetski/bow_wave_amplitude", "label": "Bugwellen-Amplitude", "min": 0.0, "max": 1.0, "step": 0.005, "src": "jetski", "prop": "bow_wave_amplitude", "desc": "Höhe der Bugwellen-Ringe.", "default": 0.095},
	{"path": "jetski/bow_wave_radius", "label": "Bugwellen-Radius", "min": 1.0, "max": 20.0, "step": 0.5, "src": "jetski", "prop": "bow_wave_radius", "desc": "Reichweite der Bugwelle.", "default": 6.5},
	{"path": "jetski/bow_wave_wavelength", "label": "Bugwellen-Wellenlänge", "min": 1.0, "max": 20.0, "step": 0.5, "src": "jetski", "prop": "bow_wave_wavelength", "desc": "Abstand der Bugwellen-Ringe.", "default": 5.0},
	{"path": "ball/restitution", "label": "Ball Restitution", "min": 0.0, "max": 1.0, "step": 0.01, "src": "ball", "prop": "restitution", "desc": "Springkraft des Balls bei Kollisionen.", "default": 0.65},
	{"path": "ball/friction", "label": "Ball Reibung", "min": 0.0, "max": 1.0, "step": 0.01, "src": "ball", "prop": "friction", "desc": "Reibung des Balls bei Kontakt.", "default": 0.35},
	{"path": "ball/air_linear_damping", "label": "Ball Luft-Dämpfung", "min": 0.0, "max": 1.0, "step": 0.01, "src": "ball", "prop": "air_linear_damping", "desc": "Bewegungsdämpfung des Balls in der Luft.", "default": 0.06},
	{"path": "ball/air_angular_damping", "label": "Ball Luft-Rotationsdämpfung", "min": 0.0, "max": 1.0, "step": 0.01, "src": "ball", "prop": "air_angular_damping", "desc": "Rotationsdämpfung des Balls in der Luft.", "default": 0.1},

]

var _ski: JetSki
var _ball: GameBall
var _root: Node
var _sliders: Dictionary = {}
var _value_labels: Dictionary = {}
var _original_labels: Dictionary = {}
var _original_values: Dictionary = {}
var _favorites: Dictionary = {}
var _favorites_box: VBoxContainer = null
var _favorite_value_labels: Dictionary = {}
var _favorite_sliders: Dictionary = {}
var _favorite_stars: Dictionary = {}
const FAVORITES_PATH: String = "user://wave_league_physics_favorites.json"
var _status: Label = null
var _save_dialog: FileDialog = null


func _init() -> void:
	initial_position = Window.WINDOW_INITIAL_POSITION_ABSOLUTE
	title = "Wave League — Physik-Tuning (F4)"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	always_on_top = true
	size = Vector2i(1000, 900)
	var main_pos: Vector2i = DisplayServer.window_get_position(DisplayServer.MAIN_WINDOW_ID)
	var main_size: Vector2i = DisplayServer.window_get_size(DisplayServer.MAIN_WINDOW_ID)
	position = main_pos + Vector2i(main_size.x + 480, 40)
	visible = false
	_build()


func setup(root: Node, jet_ski: JetSki, ball: GameBall) -> void:
	_root = root
	_ski = jet_ski
	_ball = ball
	if not is_node_ready():
		await ready
	_refresh_values()


func toggle() -> void:
	visible = not visible
	if visible:
		_refresh_values()


func _input(event: InputEvent) -> void:
	# Physik-Tuning bleibt Tastatur/Maus-only, damit der Controller während
	# des Spiels keine Werte versehentlich verstellt.
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		return
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		visible = false
		event.set_input_as_handled()


func _target_name(src: String) -> String:
	match src:
		"jetski": return "Jetski"
		"jetski_probe": return "Jetski-Probe"
		"ball": return "Ball"
		"ball_probe": return "Ball-Probe"
	return "—"


func _source_node(src: String) -> Object:
	match src:
		"jetski": return _ski
		"ball": return _ball
		"jetski_probe":
			if _ski == null:
				return null
			var found: Array[Node] = _ski.find_children("*", "BuoyancyProbe", true, false)
			return found[0] if not found.is_empty() else null
		"ball_probe":
			if _ball == null:
				return null
			var found_ball: Array[Node] = _ball.find_children("*", "BuoyancyProbe", true, false)
			return found_ball[0] if not found_ball.is_empty() else null
	return null


func _build() -> void:
	var root: Control = Control.new()
	root.name = "TuneRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = WlType.build_theme()
	add_child(root)

	var backdrop: BlueprintBackdrop = BlueprintBackdrop.new()
	backdrop.animate = false
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(backdrop)

	var panel: WlPanel = WlPanel.new()
	panel.name = "TunePanel"
	panel.anchor_left = 0.08
	panel.anchor_top = 0.04
	panel.anchor_right = 0.92
	panel.anchor_bottom = 0.96
	panel.accent = WlPalette.ORANGE
	panel.padding = 20.0
	root.add_child(panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(column)

	var header: HBoxContainer = HBoxContainer.new()
	column.add_child(header)
	var title: Label = Label.new()
	title.text = "PHYSIK-TUNING  (F4)"
	title.add_theme_font_override("font", WlType.font_display())
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", WlPalette.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	column.add_child(buttons)
	_add_button(buttons, "SPEICHERN", _on_save_user)
	_add_button(buttons, "SPEICHERN ALS…", _on_save_as)
	_add_button(buttons, "EXPORT JSON", _on_export_repo)
	_add_button(buttons, "LADEN", _on_load_user)
	_add_button(buttons, "RESET", _on_reset)
	_add_button(buttons, "SCHLIESSEN", _on_close)

	_save_dialog = FileDialog.new()
	_save_dialog.name = "SaveDialog"
	_save_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_save_dialog.title = "Physik-Werte als JSON speichern"
	_save_dialog.filters = PackedStringArray(["*.json ; JSON Dateien"])
	_save_dialog.current_path = OS.get_user_data_dir()
	_save_dialog.current_file = "physics_tuning.json"
	_save_dialog.file_selected.connect(_on_save_dialog_file)
	add_child(_save_dialog)

	_status = Label.new()
	_status.add_theme_font_override("font", WlType.font_mono())
	_status.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	_status.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	column.add_child(_status)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 200.0)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	column.add_child(scroll)

	var rows: VBoxContainer = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 4)
	scroll.add_child(rows)

	_load_favorites()
	_favorites_box = VBoxContainer.new()
	_favorites_box.name = "Favorites"
	_favorites_box.add_theme_constant_override("separation", 2)
	rows.add_child(_favorites_box)
	_rebuild_favorites()

	var groups: Dictionary = {}
	for src: String in ["jetski", "jetski_probe", "ball", "ball_probe"]:
		var group_box: VBoxContainer = VBoxContainer.new()
		group_box.name = "Group_" + src
		group_box.add_theme_constant_override("separation", 2)
		rows.add_child(group_box)

		var group_header: HBoxContainer = HBoxContainer.new()
		group_box.add_child(group_header)

		var fold: WlButton = WlButton.new()
		fold.text = "▾"
		fold.custom_minimum_size = Vector2(36.0, 28.0)
		fold.pressed.connect(_on_group_fold.bind(src, fold, group_box))
		group_header.add_child(fold)

		var group_title: Label = Label.new()
		group_title.text = _target_name(src)
		group_title.add_theme_font_override("font", WlType.font_display())
		group_title.add_theme_font_size_override("font_size", 18)
		group_title.add_theme_color_override("font_color", WlPalette.ORANGE_SOFT if src.ends_with("probe") else WlPalette.CYAN_SOFT)
		group_header.add_child(group_title)

		var group_rows: VBoxContainer = VBoxContainer.new()
		group_rows.name = "Rows"
		group_box.add_child(group_rows)
		groups[src] = group_rows

	for param: Dictionary in PARAMS:
		var src: String = String(param["src"])
		if not groups.has(src):
			continue
		var parent_rows: VBoxContainer = groups[src] as VBoxContainer
		var param_box: VBoxContainer = VBoxContainer.new()
		param_box.add_theme_constant_override("separation", 0)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var label: Label = Label.new()
		label.text = String(param["label"])
		label.custom_minimum_size = Vector2(230.0, 0.0)
		label.add_theme_font_override("font", WlType.font_mono())
		label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		label.add_theme_color_override("font_color", WlPalette.TEXT)
		row.add_child(label)

		var target: Label = Label.new()
		target.text = _target_name(src)
		target.custom_minimum_size = Vector2(110.0, 0.0)
		target.add_theme_font_override("font", WlType.font_mono())
		target.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		target.add_theme_color_override("font_color", WlPalette.ORANGE_SOFT if src.ends_with("probe") else WlPalette.CYAN_SOFT)
		row.add_child(target)

		var slider: HSlider = HSlider.new()
		slider.min_value = float(param["min"])
		slider.max_value = float(param["max"])
		slider.step = float(param["step"])
		slider.custom_minimum_size = Vector2(380.0, 22.0)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var path: String = String(param["path"])
		slider.value_changed.connect(_on_value_changed.bind(path))
		_sliders[path] = slider
		row.add_child(slider)

		var value_label: Label = Label.new()
		value_label.custom_minimum_size = Vector2(80.0, 0.0)
		value_label.add_theme_font_override("font", WlType.font_mono())
		value_label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		value_label.add_theme_color_override("font_color", WlPalette.CYAN_SOFT)
		_value_labels[path] = value_label
		row.add_child(value_label)

		var original_label: Label = Label.new()
		original_label.custom_minimum_size = Vector2(80.0, 0.0)
		original_label.add_theme_font_override("font", WlType.font_mono())
		original_label.add_theme_font_size_override("font_size", 11)
		original_label.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
		_original_labels[path] = original_label
		row.add_child(original_label)

		var reset_button: WlButton = WlButton.new()
		reset_button.text = "↺"
		reset_button.custom_minimum_size = Vector2(38.0, 26.0)
		reset_button.pressed.connect(_on_reset_value.bind(path))
		row.add_child(reset_button)

		var star: WlButton = WlButton.new()
		star.text = "★" if _favorites.has(path) else "☆"
		star.custom_minimum_size = Vector2(38.0, 26.0)
		star.pressed.connect(_on_toggle_favorite.bind(path))
		_favorite_stars[path] = star
		row.add_child(star)

		var desc: Label = Label.new()
		desc.text = String(param.get("desc", ""))
		desc.add_theme_font_override("font", WlType.font_mono())
		desc.add_theme_font_size_override("font_size", 11)
		desc.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		param_box.add_child(row)
		param_box.add_child(desc)
		parent_rows.add_child(param_box)

func _on_group_fold(src: String, button: Button, box: VBoxContainer) -> void:
	var rows_box: Node = box.get_node_or_null("Rows")
	if rows_box == null or not (rows_box is CanvasItem):
		return
	var folded: bool = (rows_box as CanvasItem).visible
	(rows_box as CanvasItem).visible = not folded
	button.text = "▸" if folded else "▾"


func _add_button(parent: HBoxContainer, text: String, callback: Callable) -> void:
	var button: WlButton = WlButton.new()
	button.text = text
	button.custom_minimum_size = Vector2(140.0, 36.0)
	button.pressed.connect(callback)
	parent.add_child(button)


func _on_value_changed(value: float, path: String) -> void:
	PhysicsTuning.set_value(path, value)
	PhysicsTuning.apply_all(_root)
	var main_slider: HSlider = _sliders[path] as HSlider
	if main_slider != null:
		main_slider.set_value_no_signal(value)
	if _favorite_sliders.has(path):
		var favorite_slider: HSlider = _favorite_sliders[path] as HSlider
		favorite_slider.set_value_no_signal(value)
	_update_value_label(path)
	if _status != null:
		_status.text = "Live geändert: " + path


func _update_value_label(path: String) -> void:
	var text: String = "%0.3f" % PhysicsTuning.get_value(path, 0.0)
	if _value_labels.has(path):
		var label: Label = _value_labels[path] as Label
		label.text = text
	if _favorite_value_labels.has(path):
		var favorite_label: Label = _favorite_value_labels[path] as Label
		favorite_label.text = text


func _load_favorites() -> void:
	if not FileAccess.file_exists(FAVORITES_PATH):
		return
	var file: FileAccess = FileAccess.open(FAVORITES_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		for key: Variant in (parsed as Dictionary).keys():
			if bool((parsed as Dictionary)[key]):
				_favorites[String(key)] = true


func _save_favorites() -> void:
	var file: FileAccess = FileAccess.open(FAVORITES_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_favorites))
	file.close()


func _on_toggle_favorite(path: String) -> void:
	if _favorites.has(path):
		_favorites.erase(path)
	else:
		_favorites[path] = true
	_save_favorites()
	if _favorite_stars.has(path):
		var star: Button = _favorite_stars[path] as Button
		star.text = "★" if _favorites.has(path) else "☆"
	_rebuild_favorites()


func _rebuild_favorites() -> void:
	if _favorites_box == null:
		return
	for child: Node in _favorites_box.get_children():
		_favorites_box.remove_child(child)
		child.queue_free()
	_favorite_value_labels.clear()
	_favorite_sliders.clear()
	var title: Label = Label.new()
	title.text = "FAVORITEN"
	title.add_theme_font_override("font", WlType.font_display())
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", WlPalette.YELLOW)
	_favorites_box.add_child(title)
	if _favorites.is_empty():
		var hint: Label = Label.new()
		hint.text = "★ neben einem Parameter setzen, um ihn hier oben zu sehen"
		hint.add_theme_font_override("font", WlType.font_mono())
		hint.add_theme_font_size_override("font_size", 11)
		hint.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
		_favorites_box.add_child(hint)
		return
	for param: Dictionary in PARAMS:
		var path: String = String(param["path"])
		if not _favorites.has(path):
			continue
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var label: Label = Label.new()
		label.text = String(param["label"])
		label.custom_minimum_size = Vector2(200.0, 0.0)
		label.add_theme_font_override("font", WlType.font_mono())
		label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		label.add_theme_color_override("font_color", WlPalette.TEXT)
		row.add_child(label)
		var target: Label = Label.new()
		target.text = _target_name(String(param["src"]))
		target.custom_minimum_size = Vector2(90.0, 0.0)
		target.add_theme_font_override("font", WlType.font_mono())
		target.add_theme_font_size_override("font_size", 11)
		target.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
		row.add_child(target)
		var favorite_slider: HSlider = HSlider.new()
		favorite_slider.min_value = float(param["min"])
		favorite_slider.max_value = float(param["max"])
		favorite_slider.step = float(param["step"])
		favorite_slider.custom_minimum_size = Vector2(160.0, 22.0)
		favorite_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		favorite_slider.value_changed.connect(_on_value_changed.bind(path))
		_favorite_sliders[path] = favorite_slider
		row.add_child(favorite_slider)
		var value: Label = Label.new()
		value.custom_minimum_size = Vector2(80.0, 0.0)
		value.add_theme_font_override("font", WlType.font_mono())
		value.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		value.add_theme_color_override("font_color", WlPalette.YELLOW)
		_favorite_value_labels[path] = value
		_update_value_label(path)
		row.add_child(value)
		var original: Label = Label.new()
		original.text = "orig %0.3f" % float(_original_values.get(path, float(param["default"])))
		original.custom_minimum_size = Vector2(80.0, 0.0)
		original.add_theme_font_override("font", WlType.font_mono())
		original.add_theme_font_size_override("font_size", 11)
		original.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
		row.add_child(original)
		var reset: WlButton = WlButton.new()
		reset.text = "↺"
		reset.custom_minimum_size = Vector2(38.0, 26.0)
		reset.pressed.connect(_on_reset_value.bind(path))
		row.add_child(reset)
		var star: WlButton = WlButton.new()
		star.text = "★"
		star.custom_minimum_size = Vector2(38.0, 26.0)
		star.pressed.connect(_on_toggle_favorite.bind(path))
		row.add_child(star)
		_favorites_box.add_child(row)


func _refresh_values() -> void:
	for param: Dictionary in PARAMS:
		var path: String = String(param["path"])
		var source: Object = _source_node(String(param["src"]))
		var fallback: float = float(source.get(String(param["prop"]))) if source != null else float(param["default"])
		if not _original_values.has(path):
			_original_values[path] = fallback
		var original: float = float(_original_values[path])
		PhysicsTuning.register(path, original)
		var value: float = PhysicsTuning.get_value(path, original)
		var slider: HSlider = _sliders[path] as HSlider
		slider.set_value_no_signal(value)
		if _favorite_sliders.has(path):
			var favorite_slider: HSlider = _favorite_sliders[path] as HSlider
			favorite_slider.set_value_no_signal(value)
		_update_value_label(path)
		if _original_labels.has(path):
			var original_label: Label = _original_labels[path] as Label
			original_label.text = "orig %0.3f" % original
	_rebuild_favorites()


func _on_reset_value(path: String) -> void:
	if not _original_values.has(path):
		return
	var original: float = float(_original_values[path])
	PhysicsTuning.set_value(path, original)
	PhysicsTuning.apply_all(_root)
	var slider: HSlider = _sliders[path] as HSlider
	if slider != null:
		slider.set_value_no_signal(original)
	if _favorite_sliders.has(path):
		var favorite_slider: HSlider = _favorite_sliders[path] as HSlider
		favorite_slider.set_value_no_signal(original)
	_update_value_label(path)
	if _status != null:
		_status.text = "Zurückgesetzt: %s = %0.3f" % [path, original]


func _on_save_user() -> void:
	var ok: bool = PhysicsTuning.save_to(PhysicsTuning.USER_PATH, _root)
	_status.text = "Gespeichert: %s" % PhysicsTuning.USER_PATH if ok else "Speichern fehlgeschlagen"


func _on_save_as() -> void:
	if _save_dialog == null:
		return
	_save_dialog.current_path = OS.get_user_data_dir()
	_save_dialog.popup_centered(Vector2i(800, 600))


func _on_save_dialog_file(path: String) -> void:
	var ok: bool = PhysicsTuning.save_to(path, _root)
	_status.text = "Gespeichert: %s" % path if ok else "Speichern fehlgeschlagen: %s" % path


func _on_export_repo() -> void:
	# Im Export ist res:// nur lesbar -> dort in den User-Ordner schreiben.
	var path: String = PhysicsTuning.REPO_PATH if Engine.is_editor_hint() else "user://physics_tuning_export.json"
	var ok: bool = PhysicsTuning.save_to(path, _root)
	_status.text = "Exportiert: %s" % path if ok else "Export fehlgeschlagen"


func _on_load_user() -> void:
	if PhysicsTuning.load_from(PhysicsTuning.USER_PATH):
		PhysicsTuning.apply_all(_root)
		_refresh_values()
		_status.text = "Geladen: %s" % PhysicsTuning.USER_PATH
	else:
		_status.text = "Keine Datei: %s" % PhysicsTuning.USER_PATH


func _on_reset() -> void:
	for raw_path: Variant in _original_values.keys():
		PhysicsTuning.set_value(String(raw_path), float(_original_values[raw_path]))
	PhysicsTuning.apply_all(_root)
	_refresh_values()
	_status.text = "Alle Werte auf Original zurückgesetzt"


func _on_close() -> void:
	visible = false
