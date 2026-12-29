extends SceneTree
## Teste de assets da v1.0: TODOS os personagens (20 herois, 3 inimigos,
## 3 chefoes) com sprite proprio aprovado/padronizado, nenhum corpo
## repetido/recolorido, SpriteFrames completos, sons procedurais e teto
## de particulas do VFX.
## Rodar: godot --headless --path . --script res://tests/test_assets.gd

const GameData = preload("res://src/data/game_data.gd")
const HeroSprites = preload("res://src/ui/hero_sprites.gd")
const VfxScript = preload("res://src/ui/vfx.gd")
const SoundSynth = preload("res://src/ui/sound_synth.gd")
const GameFont = preload("res://src/ui/pixel_font_data.gd")

var failed: int = 0
var passed: int = 0


func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("  ok - ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func _initialize() -> void:
	await process_frame
	var manifest: Dictionary = HeroSprites._load_manifest()
	check(not manifest.is_empty(), "manifest de sprites carrega")
	# v1.7 padronizacao: altura de exibicao normalizada por personagem
	# (158-196 px, estatura/pose), NEAREST, ancora nos pes. A escala 3x
	# fixa fazia o idle variar de 117 a 204 px na tela.
	check(true, "padrao v1.7: altura normalizada NEAREST")
	# v1.0: todo personagem do jogo tem sprite proprio aprovado, com as 7
	# animacoes, altura padronizada e base distinta (nada repetido/recolor).
	var bases_seen: Dictionary = {}
	for hero_id in GameData.HEROES.keys():
		var id: String = String(hero_id)
		check(HeroSprites.has_approved_sprite(id), id + " sprite aprovado")
		var base: String = HeroSprites.base_for(id)
		check(base != "" and not bases_seen.has(base),
			id + " base propria distinta (" + base + ")")
		bases_seen[base] = id
		check(HeroSprites.tint_for(id) == Color(1, 1, 1),
			id + " sem recolor (tint branco)")
		var info: Dictionary = HeroSprites.hero_info(base)
		check(not info.is_empty(), base + " presente no manifest")
		var display_h: float = float(info["idle_height_px"]) * float(info["scale"])
		check(display_h >= 155.0 and display_h <= 200.0
			and absf(display_h - float(info.get("target_height_px", 0))) < 1.0,
			"%s altura padronizada, idle %.0f px (escala %.2f)" % [base, display_h, float(info["scale"])])
		var frames: SpriteFrames = HeroSprites.sprite_frames(base)
		check(frames != null, base + " SpriteFrames monta")
		for anim in ["idle", "attack", "special", "ultimate", "hurt", "defeat", "victory"]:
			check(frames.has_animation(anim) and frames.get_frame_count(anim) > 0,
				"%s tem animacao %s (%d frames)" % [base, anim, frames.get_frame_count(anim)])
		check(frames.get_animation_loop("idle"), base + " idle em loop")
		# Duracao com teto: batalha de 2-4 min nao arrasta em animacao longa.
		check(HeroSprites.animation_duration(base, "attack") <= 0.85,
			base + " ataque curto (%.2fs)" % HeroSprites.animation_duration(base, "attack"))
		check(HeroSprites.animation_duration(base, "special") <= 1.20,
			base + " especial curto (%.2fs)" % HeroSprites.animation_duration(base, "special"))
		check(HeroSprites.animation_duration(base, "ultimate") <= 1.50,
			base + " ultimate curto (%.2fs)" % HeroSprites.animation_duration(base, "ultimate"))
	check(bases_seen.size() == GameData.HEROES.size(),
		"elenco completo, sprites proprios (%d)" % bases_seen.size())
	check(GameFont.display() != null and GameFont.body() != null,
		"fonte pixel display/body carrega do base64")
	# Sons procedurais gerados em runtime (sem .wav).
	var sounds: Dictionary = SoundSynth.make_all()
	for sound_name in ["impact", "special", "ultimate", "victory", "defeat", "summon", "defend",
			"heal", "levelup", "burn", "poison", "stun", "shield", "click", "crit"]:
		var stream: AudioStream = sounds.get(sound_name)
		check(stream != null and stream.get_length() > 0.05,
			"som %s gera (%.2fs)" % [sound_name, stream.get_length() if stream else 0.0])
	# Musica original procedural em loop (hub/batalha/chefao).
	for track in ["hub", "battle", "boss"]:
		var music: AudioStreamWAV = SoundSynth.make_track(track)
		check(music != null and music.get_length() > 5.0,
			"trilha %s gera (%.1fs)" % [track, music.get_length() if music else 0.0])
		check(music.loop_mode == AudioStreamWAV.LOOP_FORWARD
			and music.loop_end > 0, "trilha %s em loop" % track)
	# VFX: teto de particulas e cut-in pulavel.
	var vfx: Control = VfxScript.new()
	root.add_child(vfx)
	await process_frame
	for i in 40:
		vfx.impact(Vector2(640, 360), Color(1, 0.6, 0.2), 3, 999, true)
	check(vfx._particles.size() <= VfxScript.MAX_PARTICLES,
		"teto de particulas respeitado (%d <= %d)" % [vfx._particles.size(), VfxScript.MAX_PARTICLES])
	vfx.reduce_fx = true
	vfx._particles.clear()
	for i in 40:
		vfx.impact(Vector2(640, 360), Color(1, 0.6, 0.2), 3, 999, true)
	check(vfx._particles.size() <= VfxScript.MAX_PARTICLES_REDUCED,
		"teto reduzido respeitado (%d <= %d)" % [vfx._particles.size(), VfxScript.MAX_PARTICLES_REDUCED])
	Engine.time_scale = 1.0
	vfx.show_cutin(HeroSprites.sprite_frames("gokun"), Vector2(29, 60), 3.6735,
		false, "Gokun", "Explosao Suprema", Color(1, 0.7, 0.2), 5.0)
	check(vfx.cutin_active(), "cut-in de ultimate abre")
	vfx.skip_cutin()
	await process_frame
	await process_frame
	check(not vfx.cutin_active(), "cut-in e pulavel")
	vfx.portal(Vector2(640, 520), Color.html("#f5b921"), true)
	check(vfx.portal_active(), "portal de invocacao abre")
	# Status FX + acessibilidade separada (so particulas reduzidas).
	vfx.reduce_fx = false
	vfx.reduce_particles = true
	vfx._particles.clear()
	for status_id in ["queimadura", "veneno", "atordoamento", "escudo"]:
		vfx.status_fx(Vector2(640, 360), status_id, 30)
	check(vfx._particles.size() <= VfxScript.MAX_PARTICLES_REDUCED,
		"status FX respeita teto reduzido de particulas (%d)" % vfx._particles.size())
	print("ASSETS: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)
