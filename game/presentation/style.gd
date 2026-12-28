class_name Style
## Personal movement on top of the shared clips (docs/06). Presentation only: the simulation never reads this.
## lean: chest pitch in rad, sway: shoulder roll while moving, arms: elbows away from the body, low: extra knee bend while standing (m),
## idle: standing clip, kick: knee bend in the air on jump shots (left, right), cele: winning gesture, beat: idle breathing speed.
const OF := {
	"lok": {"lean": 0.03, "sway": 0.07, "arms": 0.02, "low": 0.035, "idle": "ready", "kick": [0.25, 0.10], "cele": 2, "beat": 1.25},
	"mika": {"lean": -0.03, "sway": 0.025, "arms": -0.02, "low": 0.0, "idle": "idle", "kick": [0.10, 0.65], "cele": 0, "beat": 0.95},
	"rocco": {"lean": 0.09, "sway": 0.05, "arms": 0.12, "low": 0.045, "idle": "ready", "kick": [0.0, 0.0], "cele": 1, "beat": 1.0},
	"imani": {"lean": 0.0, "sway": 0.045, "arms": 0.05, "low": 0.01, "idle": "ready", "kick": [0.45, 0.45], "cele": 1, "beat": 1.35},
	"chiu": {"lean": -0.02, "sway": 0.06, "arms": 0.06, "low": 0.0, "idle": "idle", "kick": [0.05, 0.05], "cele": 0, "beat": 0.75},
	"bao": {"lean": 0.05, "sway": 0.095, "arms": 0.17, "low": 0.02, "idle": "idle", "kick": [0.0, 0.12], "cele": 2, "beat": 0.65},
	"ning": {"lean": 0.06, "sway": 0.03, "arms": 0.04, "low": 0.05, "idle": "ready", "kick": [0.15, 0.15], "cele": 0, "beat": 0.85},
	"nuno": {"lean": -0.04, "sway": 0.02, "arms": -0.01, "low": 0.0, "idle": "idle", "kick": [0.05, 0.40], "cele": 0, "beat": 0.70},
	"hoi": {"lean": 0.01, "sway": 0.04, "arms": 0.10, "low": 0.02, "idle": "ready", "kick": [0.20, 0.35], "cele": 2, "beat": 1.0},
	"teo": {"lean": 0.08, "sway": 0.08, "arms": 0.15, "low": 0.04, "idle": "ready", "kick": [0.0, 0.05], "cele": 1, "beat": 0.8},
	"sena": {"lean": 0.04, "sway": 0.055, "arms": 0.03, "low": 0.015, "idle": "ready", "kick": [0.40, 0.20], "cele": 1, "beat": 1.3},
	"lou": {"lean": -0.01, "sway": 0.07, "arms": 0.08, "low": 0.0, "idle": "idle", "kick": [0.10, 0.10], "cele": 2, "beat": 0.75}}
static func of(id: String) -> Dictionary: return OF.get(id, OF.lok)
