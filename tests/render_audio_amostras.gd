extends SceneTree
## Renderiza amostras WAV de conferencia do audio procedural (v1.9).
## Uso: godot --headless --path . --script res://tests/render_audio_amostras.gd \
##        -- /caminho/absoluto/de/saida
## Sem argumento: grava em ../v1.9/audio-amostras/ (relativo ao projeto).

const GameData = preload("res://src/data/game_data.gd")
const SoundSynth = preload("res://src/ui/sound_synth.gd")

const NEW_HEROES: Array = [
	"hero_escanoro", "hero_sasuken", "hero_meliodo", "hero_aizeno",
	"hero_acer", "hero_erzana", "hero_killuo", "hero_astaro",
]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else \
		ProjectSettings.globalize_path("res://../v1.9/audio-amostras")
	DirAccess.make_dir_recursive_absolute(out_dir)
	SoundSynth.clear_caches()
	var count: int = 0
	for key in SoundSynth.SFX_KEYS:
		var stream: AudioStreamWAV = SoundSynth.make_sfx(String(key))
		if stream != null and stream.save_to_wav(
				out_dir.path_join("sfx_" + String(key) + ".wav")) == OK:
			count += 1
	for track in SoundSynth.TRACK_KEYS:
		var stream: AudioStreamWAV = SoundSynth.make_track(String(track))
		if stream != null and stream.save_to_wav(
				out_dir.path_join("track_" + String(track) + ".wav")) == OK:
			count += 1
	for hero_id in NEW_HEROES:
		var elem: String = GameData.element_of(String(hero_id))
		for kind in ["basic", "special", "ultimate"]:
			var stream: AudioStreamWAV = SoundSynth.make_hero_skill(
				String(hero_id), kind, elem)
			var name: String = "hero_%s_%s.wav" % [
				String(hero_id).trim_prefix("hero_"), kind]
			if stream != null and stream.save_to_wav(
					out_dir.path_join(name)) == OK:
				count += 1
		print("motif ", hero_id, " ", SoundSynth.hero_motif_info(
			String(hero_id), elem))
	print("AMOSTRAS: %d WAV em %s" % [count, out_dir])
	quit(0 if count > 0 else 1)
