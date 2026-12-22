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
	"bao": {"lean": 0.05, "sway": 0.095, "arms": 0.17, "low": 0.02, "idle": "idle", "kick": [0.0, 0.12], "cele": 2, "beat": 0.65}}
static func of(id: String) -> Dictionary: return OF.get(id, OF.lok)
