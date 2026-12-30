extends SceneTree
## Teste do sistema de audio v1.6: catalogo SFX completo, trilhas BGM,
## identidade sonora por heroi/habilidade e AudioDirector (unlock, pool
## com prioridade, crossfade, volume/mudo, persistencia).
## Rodar: godot --headless --path . --script res://tests/test_audio.gd

const GameData = preload("res://src/data/game_data.gd")
const SoundSynth = preload("res://src/ui/sound_synth.gd")
const AudioDirector = preload("res://src/ui/audio_director.gd")

var failed: int = 0
var passed: int = 0


func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("  ok - ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func _peak(stream: AudioStreamWAV) -> int:
	var peak: int = 0
	var data: PackedByteArray = stream.data
	var i: int = 0
	while i + 1 < data.size():
		peak = maxi(peak, absi(data.decode_s16(i)))
		i += 64
	return peak


func _initialize() -> void:
	await process_frame

	# ------------------------------------------------------ catalogo de SFX
	SoundSynth.clear_caches()
	var t0: int = Time.get_ticks_msec()
	var all: Dictionary = SoundSynth.make_all()
	var all_ms: int = Time.get_ticks_msec() - t0
	print("  [tempo] make_all (%d SFX): %d ms" % [all.size(), all_ms])
	check(all.size() == SoundSynth.SFX_KEYS.size(),
		"catalogo completo (%d chaves)" % all.size())
	for key in ["nav", "select", "confirm", "cancel", "basic", "basic_fogo",
			"basic_vento", "basic_terra", "basic_agua", "special", "ultimate",
			"explosion", "hurt", "heal", "buff", "debuff", "victory", "defeat"]:
		check(all.has(key), "SFX pedido existe: " + key)
	var silent: Array = []
	var bad_len: Array = []
	for key in all.keys():
		var stream: AudioStreamWAV = all[key]
		if stream == null or stream.data.is_empty() or _peak(stream) < 1000:
			silent.append(key)
		if stream.get_length() < 0.03 or stream.get_length() > 2.5:
			bad_len.append(key)
	check(silent.is_empty(), "nenhum SFX vazio/silencioso %s" % str(silent))
	check(bad_len.is_empty(), "duracoes de SFX saneadas %s" % str(bad_len))
	check(SoundSynth.make_sfx("nao_existe") == null, "chave desconhecida = null")
	check(SoundSynth.make_sfx("confirm") == all["confirm"],
		"make_sfx usa cache (mesma instancia)")

	# ------------------------------------------------------------ trilhas BGM
	SoundSynth.clear_caches()
	var track_hashes: Dictionary = {}
	for track in SoundSynth.TRACK_KEYS:
		var start: int = Time.get_ticks_msec()
		var stream: AudioStreamWAV = SoundSynth.make_track(String(track))
		print("  [tempo] trilha %s: %d ms (%.1fs)" % [track,
			Time.get_ticks_msec() - start, stream.get_length()])
		check(stream != null and not stream.data.is_empty()
			and _peak(stream) > 1000, "trilha audivel: " + String(track))
		track_hashes[hash(stream.data)] = track
		if track in ["victory", "defeat"]:
			check(stream.loop_mode == AudioStreamWAV.LOOP_DISABLED,
				"stinger sem loop: " + String(track))
		else:
			check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD
				and stream.loop_end > 0, "loop chiptune: " + String(track))
	check(track_hashes.size() == SoundSynth.TRACK_KEYS.size(),
		"todas as trilhas soam diferentes")
	check(SoundSynth.make_track("hub") == SoundSynth.make_track("menu"),
		"alias hub = menu (compatibilidade v1.5)")

	# ------------------------------------------- identidade por heroi/habilidade
	var hero_ids: Array = GameData.HEROES.keys()
	print("  [info] herois no GameData: ", hero_ids.size())
	SoundSynth.clear_caches()
	t0 = Time.get_ticks_msec()
	var special_hashes: Dictionary = {}
	for hero_id in hero_ids:
		var stream: AudioStreamWAV = SoundSynth.make_hero_skill(
			String(hero_id), "special", GameData.element_of(String(hero_id)))
		special_hashes[hash(stream.data)] = hero_id
	print("  [tempo] %d especiais de heroi: %d ms" % [hero_ids.size(),
		Time.get_ticks_msec() - t0])
	check(special_hashes.size() == hero_ids.size(),
		"especial proprio p/ cada heroi (%d distintos de %d)"
		% [special_hashes.size(), hero_ids.size()])
	var sample: String = String(hero_ids[0])
	var elem: String = GameData.element_of(sample)
	var basic: AudioStreamWAV = SoundSynth.make_hero_skill(sample, "basic", elem)
	var special: AudioStreamWAV = SoundSynth.make_hero_skill(sample, "special", elem)
	var ultimate: AudioStreamWAV = SoundSynth.make_hero_skill(sample, "ultimate", elem)
	check(hash(basic.data) != hash(special.data)
		and hash(special.data) != hash(ultimate.data),
		"basic/especial/ultimate do mesmo heroi diferem")
	check(ultimate.get_length() > special.get_length()
		and special.get_length() > basic.get_length(),
		"ultimate mais longa que especial mais longa que basic")
	var before: int = hash(special.data)
	SoundSynth.clear_caches()
	check(hash(SoundSynth.make_hero_skill(sample, "special", elem).data) == before,
		"motivo deterministico (mesmo heroi = mesmo som)")
	var info: Dictionary = SoundSynth.hero_motif_info(sample, elem)
	check(info["notes"].size() == 4 and String(info["wave"]) != "",
		"hero_motif_info descreve o motivo: " + str(info))

	# --------------------------------------- expansao v1.9 + motivos autorais
	for key in SoundSynth.EXPANSION_SFX_KEYS:
		check(all.has(key), "SFX de expansao existe: " + String(key))
	for track in ["torre", "raid", "loja"]:
		check(SoundSynth.TRACK_KEYS.has(track),
			"trilha de expansao existe: " + track)
	var authored_ids: Array = ["hero_escanoro", "hero_sasuken",
		"hero_meliodo", "hero_aizeno", "hero_acer", "hero_erzana",
		"hero_killuo", "hero_astaro"]
	var motif_signatures: Dictionary = {}
	for hero_id in authored_ids:
		var minfo: Dictionary = SoundSynth.hero_motif_info(String(hero_id),
			GameData.element_of(String(hero_id)))
		check(bool(minfo["authored"]) and String(minfo["texture"]) != "",
			"motivo autoral: " + String(hero_id))
		motif_signatures[str(minfo["notes"]) + str(minfo["rhythm_pattern"])
			+ String(minfo["wave"])] = hero_id
	check(motif_signatures.size() == authored_ids.size(),
		"8 motivos autorais distintos (notas+ritmo+timbre)")

	# ------------------------------------------------------------- diretor
	var audio = AudioDirector.new()
	root.add_child(audio)
	await process_frame
	check(not audio.is_unlocked(), "comeca travado (autoplay web)")
	check(not audio.play_sfx("confirm"), "SFX antes do unlock e ignorado")
	check(not audio.play_music("menu"), "musica antes do unlock so enfileira")
	check(audio.current_track() == "menu", "trilha desejada guardada")
	audio.apply_settings({"music_volume": 70, "sfx_volume": 90, "muted": false})
	check(absf(audio.music_volume() - 0.7) < 0.001
		and absf(audio.sfx_volume() - 0.9) < 0.001,
		"apply_settings aceita % legado do save (70/90)")
	check(audio.unlock(), "unlock no primeiro gesto")
	check(not audio.unlock(), "unlock idempotente")
	await process_frame
	check(audio.is_music_playing() and audio.current_track() == "menu",
		"musica enfileirada toca apos unlock")

	# crossfade menu -> battle
	check(audio.play_music("battle", 0.2), "troca para batalha")
	check(audio.current_track() == "battle", "trilha atual = battle")
	await create_timer(0.45).timeout
	var playing_music: int = 0
	for player in audio._music_players:
		if player.playing:
			playing_music += 1
			check(player.stream == SoundSynth.make_track("battle"),
				"player ativo e o da batalha")
			check(absf(player.volume_db) < 0.5,
				"volume final do crossfade ~0 dB (%.2f)" % player.volume_db)
	check(playing_music == 1, "crossfade termina com 1 trilha tocando")
	check(audio.play_music("battle"), "mesma trilha = no-op sem reiniciar")

	# anti-empilhamento de interface
	check(audio.play_sfx("nav"), "nav toca")
	check(not audio.play_sfx("nav"), "nav nao empilha")
	await create_timer(0.15).timeout

	# pool: enche as 8 vozes, clique nao entra, ultimate fura roubando
	# (preload antes: sintese sob demanda nao e o que esta sob teste e,
	# sob carga, estourava a duracao dos SFX curtos = flake)
	audio.preload_sfx(["impact", "crit", "explosion", "hurt", "heal",
		"buff", "debuff", "shield", "click"])
	for key in ["impact", "crit", "explosion", "hurt", "heal", "buff",
			"debuff", "shield"]:
		audio.play_sfx(key)
	check(audio.active_voice_count() == AudioDirector.MAX_VOICES,
		"pool no teto de %d vozes" % AudioDirector.MAX_VOICES)
	check(not audio.play_sfx("click"), "clique nao rouba voz do pool cheio")
	check(audio.play_hero_skill(sample, "ultimate", elem),
		"ultimate fura o pool cheio")
	check(audio.active_voice_count() <= AudioDirector.MAX_VOICES,
		"teto de vozes respeitado apos roubo")
	check(audio.active_voice_keys().has("hero:" + sample + ":ultimate"),
		"voz da ultimate presente no pool")

	# volume independente + mudo + persistencia
	audio.set_music_volume(0.5)
	var music_idx: int = AudioServer.get_bus_index("Music")
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	check(absf(AudioServer.get_bus_volume_db(music_idx)
		- linear_to_db(0.5)) < 0.01, "volume de musica aplica no bus")
	check(absf(AudioServer.get_bus_volume_db(sfx_idx)
		- linear_to_db(0.9)) < 0.01, "volume de SFX independente")
	audio.set_muted(true)
	check(AudioServer.is_bus_mute(music_idx) and AudioServer.is_bus_mute(sfx_idx),
		"mudo geral silencia os dois buses")
	var saved: Dictionary = audio.get_settings()
	check(absf(float(saved["music_volume"]) - 0.5) < 0.001
		and bool(saved["muted"]), "get_settings p/ salvar no save")
	audio.apply_settings({"music_volume": 0.25, "sfx_volume": 1.0,
		"muted": false})
	check(not AudioServer.is_bus_mute(music_idx)
		and absf(audio.music_volume() - 0.25) < 0.001,
		"apply_settings 0..1 restaura e desmuta")
	audio.stop_music(0.1)
	await create_timer(0.3).timeout
	check(not audio.is_music_playing() and audio.current_track() == "",
		"stop_music encerra a trilha")

	print("AUDIO: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)
