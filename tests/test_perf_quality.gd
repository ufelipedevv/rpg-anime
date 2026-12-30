extends SceneTree
## Portao de performance/qualidade (v1.9, frente PERFORMANCE).
## Orcamentos que protegem moto g05 / iPhone Safari / PC fraco:
## - medir card (idle_bounds) NAO carrega o conjunto completo;
## - cache de conjuntos completos tem teto (LRU), despejo nao quebra
##   quem esta usando;
## - idle leve existe e e muito menor que o conjunto completo;
## - PixelWipe parado nao gasta _process;
## - nos por tela e responsivo 16:9 / 20:9 / 4:3 / retrato.
## Rodar: godot --headless --path . --script res://tests/test_perf_quality.gd

const HeroSprites = preload("res://src/ui/hero_sprites.gd")
const PixelKit = preload("res://src/ui/pixel_kit.gd")
const UiKit = preload("res://src/ui/ui_kit.gd")

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	_test_idle_bounds_lazy()
	_test_idle_frames_light()
	_test_full_cache_lru()
	_test_caches_consistent()
	_test_pixel_wipe_process()
	_test_project_settings()
	_test_rodada1_perf()
	await _test_screens_nodes_responsive()
	print("PERF/QUALIDADE: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("  ok - ", label)
	else:
		failed += 1
		push_error("FAIL - " + label)
		print("  FALHOU - ", label)


func _vram_of(frames: SpriteFrames, seen: Dictionary) -> int:
	var total: int = 0
	for anim in frames.get_animation_names():
		for i in frames.get_frame_count(anim):
			var tex: Texture2D = frames.get_frame_texture(anim, i)
			if tex == null or seen.has(tex.get_instance_id()):
				continue
			seen[tex.get_instance_id()] = true
			total += tex.get_width() * tex.get_height() * 4
	return total


func _test_idle_bounds_lazy() -> void:
	var before: int = HeroSprites.cached_base_count()
	var t0: int = Time.get_ticks_msec()
	var nonzero: int = 0
	for hero_id in HeroSprites.APPROVED_IDS:
		if HeroSprites.idle_bounds(String(hero_id)).size != Vector2.ZERO:
			nonzero += 1
	var ms: int = Time.get_ticks_msec() - t0
	print("PERF idle_bounds %d herois: %d ms" % [HeroSprites.APPROVED_IDS.size(), ms])
	check(nonzero == HeroSprites.APPROVED_IDS.size(),
		"idle_bounds valido nos %d personagens" % nonzero)
	check(HeroSprites.cached_base_count() == before,
		"idle_bounds nao carrega conjunto completo (cache %d -> %d)"
		% [before, HeroSprites.cached_base_count()])


func _test_idle_frames_light() -> void:
	var seen_idle: Dictionary = {}
	var vram_idle: int = 0
	var t0: int = Time.get_ticks_msec()
	for hero_id in HeroSprites.APPROVED_IDS:
		var base: String = HeroSprites.base_for(String(hero_id))
		var frames: SpriteFrames = HeroSprites.idle_frames(base)
		if frames == null or frames.get_animation_names().size() != 1 \
				or not frames.has_animation("idle"):
			check(false, "idle_frames so idle: " + base)
			return
		vram_idle += _vram_of(frames, seen_idle)
	var ms: int = Time.get_ticks_msec() - t0
	print("PERF idle %d herois (soma com despejo): %d texturas, %.1f MiB VRAM, %d ms"
		% [HeroSprites.APPROVED_IDS.size(), seen_idle.size(),
			float(vram_idle) / 1048576.0, ms])
	# Rodada 6: 154 personagens somam 28,4 MiB de idle -- o orcamento
	# e do CACHE residente (LRU 48), nao da soma de todos.
	check(HeroSprites.idle_cached_count() <= HeroSprites.MAX_CACHED_IDLE_BASES,
		"cache idle respeita teto LRU (%d <= %d)"
		% [HeroSprites.idle_cached_count(), HeroSprites.MAX_CACHED_IDLE_BASES])
	var seen_cached: Dictionary = {}
	var vram_cached: int = 0
	for base in HeroSprites._idle_frames_cache.keys():
		vram_cached += _vram_of(HeroSprites._idle_frames_cache[base], seen_cached)
	print("PERF idle residente: %d bases, %.1f MiB VRAM"
		% [HeroSprites.idle_cached_count(), float(vram_cached) / 1048576.0])
	check(vram_cached < 16 * 1048576,
		"idle residente abaixo de 16 MiB de VRAM (%.1f)"
		% (float(vram_cached) / 1048576.0))
	var tex: Texture2D = HeroSprites.idle_texture("hero_gokun")
	check(tex != null, "idle_texture devolve frame do idle sem conjunto completo")
	check(HeroSprites.idle_texture("hero_inexistente") == null,
		"idle_texture de id desconhecido e null")


func _test_full_cache_lru() -> void:
	# Segura referencia do primeiro e carrega todos: despejo do cache
	# nao pode invalidar quem esta em uso na tela.
	var first_base: String = HeroSprites.base_for(
		String(HeroSprites.APPROVED_IDS[0]))
	var held: SpriteFrames = HeroSprites.sprite_frames(first_base)
	var seen_full: Dictionary = {}
	var vram_full: int = 0
	var t0: int = Time.get_ticks_msec()
	for hero_id in HeroSprites.APPROVED_IDS:
		var base: String = HeroSprites.base_for(String(hero_id))
		var frames: SpriteFrames = HeroSprites.sprite_frames(base)
		if frames == null or frames.get_animation_names().size() != 7:
			check(false, "conjunto completo com 7 animacoes: " + base)
			return
		vram_full += _vram_of(frames, seen_full)
	var ms: int = Time.get_ticks_msec() - t0
	print("PERF conjunto completo %d herois: %d texturas, %.1f MiB VRAM, %d ms (soma com despejo)"
		% [HeroSprites.APPROVED_IDS.size(), seen_full.size(),
			float(vram_full) / 1048576.0, ms])
	check(HeroSprites.cached_base_count() <= HeroSprites.MAX_CACHED_BASES,
		"cache completo respeita teto LRU (%d <= %d)"
		% [HeroSprites.cached_base_count(), HeroSprites.MAX_CACHED_BASES])
	check(held != null and held.has_animation("ultimate")
		and held.get_frame_count("idle") > 0,
		"SpriteFrames despejado continua valido para quem segura")
	var again: SpriteFrames = HeroSprites.sprite_frames(first_base)
	check(again != null and again.get_animation_names().size() == 7,
		"base despejada recarrega completa sob demanda")


func _test_caches_consistent() -> void:
	var d1: float = HeroSprites.animation_duration("gokun", "ultimate")
	var d2: float = HeroSprites.animation_duration("gokun", "ultimate")
	check(d1 > 0.0 and d1 == d2, "animation_duration estavel e cacheada")
	check(HeroSprites.animation_duration("gokun", "nao_existe") == 0.0,
		"animation_duration de animacao ausente e 0")
	var c1: Color = HeroSprites.energy_color("hero_gokun")
	check(c1 == HeroSprites.energy_color("hero_gokun"),
		"energy_color estavel e cacheada")
	var map_ok: bool = true
	for hero_id in HeroSprites.APPROVED_IDS:
		if not HeroSprites.has_approved_sprite(String(hero_id)):
			map_ok = false
	check(map_ok and not HeroSprites.has_approved_sprite("hero_hana"),
		"has_approved_sprite cobre os %d e rejeita removido" % HeroSprites.APPROVED_IDS.size())


func _test_pixel_wipe_process() -> void:
	var wipe: Control = PixelKit.PixelWipe.new()
	root.add_child(wipe)
	# _ready roda ao entrar na arvore; sem frame, chama direto se preciso.
	if not wipe.is_node_ready():
		wipe._ready()
	check(not wipe.is_processing(), "PixelWipe parado nao processa")
	wipe.play()
	check(wipe.is_processing() and wipe.visible, "PixelWipe play() processa")
	wipe._process(1.0)
	check(not wipe.is_processing() and not wipe.visible,
		"PixelWipe termina e desliga o _process")
	wipe.queue_free()


func _test_project_settings() -> void:
	check(String(ProjectSettings.get_setting(
		"display/window/stretch/mode")) == "canvas_items",
		"stretch canvas_items")
	check(String(ProjectSettings.get_setting(
		"display/window/stretch/aspect")) == "expand",
		"stretch aspect expand (responsivo sem corte)")
	check(int(ProjectSettings.get_setting(
		"physics/common/physics_ticks_per_second")) <= 30,
		"fisica vazia a no maximo 30 Hz")
	check(int(ProjectSettings.get_setting(
		"rendering/textures/canvas_textures/default_texture_filter")) == 0,
		"filtro de textura NEAREST (pixel sem borrao)")


func _count_nodes(node: Node) -> int:
	var total: int = 1
	for child in node.get_children():
		total += _count_nodes(child)
	return total


func _test_screens_nodes_responsive() -> void:
	await process_frame
	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		check(false, "cena principal carrega")
		return
	var main: Control = scene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.save.data["chosen_hero_id"] = "hero_gokun"
	main.save.data["roster"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]
	main.save.data["team"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]
	main.save.data["tutorial_done"] = true
	var screens: Array = [
		["hub", "show_hub"], ["elenco", "show_collection"],
		["invocacao", "show_summon"], ["capitulos", "show_chapters"],
		["torre", "show_tower"], ["batalha", "show_battle"],
	]
	for entry in screens:
		var t0: int = Time.get_ticks_msec()
		main.call(String(entry[1]))
		await process_frame
		var nodes: int = _count_nodes(main)
		print("PERF tela %s: %d nos, monta em %d ms"
			% [entry[0], nodes, Time.get_ticks_msec() - t0])
		check(nodes < 2500, "tela %s abaixo de 2500 nos (%d)"
			% [entry[0], nodes])
	# Responsivo: tamanhos reais de aparelho, overlay so no retrato.
	var sizes: Array = [
		Vector2i(1280, 720), # 16:9
		Vector2i(1600, 720), # 20:9 (moto g05 deitado aprox.)
		Vector2i(1024, 768), # 4:3 (iPad)
		Vector2i(720, 1280), # retrato
	]
	for size in sizes:
		root.size = size
		await process_frame
		await process_frame
		await process_frame
		var portrait: bool = size.y > size.x
		var overlay_on: bool = main.orientation_overlay != null \
			and main.orientation_overlay.visible
		print("PERF viewport %s overlay=%s nos=%d"
			% [str(size), str(overlay_on), _count_nodes(main)])
		check(overlay_on == portrait,
			"overlay 'vire o celular' so no retrato (%s)" % str(size))
	root.size = Vector2i(1280, 720)
	await process_frame
	main.queue_free()


## Rodada 1: idle_bounds pre-computado no manifest (sem get_image na
## 1a abertura), placas ui-kit importadas em altura ~112 px (VRAM
## 41 -> ~17 MiB) e cache do kit com teto LRU.
func _test_rodada1_perf() -> void:
	var t0: int = Time.get_ticks_msec()
	for hero_id in HeroSprites.APPROVED_IDS:
		HeroSprites.idle_bounds(String(hero_id))
	var ms: int = Time.get_ticks_msec() - t0
	print("PERF idle_bounds %d (manifest): %d ms" % [HeroSprites.APPROVED_IDS.size(), ms])
	check(ms < 250, "idle_bounds do elenco < 250 ms (%d)" % ms)
	# Manifest bate com o calculo real (amostra de 3 herois).
	for hero_id in ["hero_gokun", "hero_escanoro", "boss_sukun"]:
		var base: String = HeroSprites.base_for(hero_id)
		var frames: SpriteFrames = HeroSprites.idle_frames(base)
		var real: Rect2 = Rect2()
		for i in frames.get_frame_count("idle"):
			var used: Rect2 = Rect2(
				frames.get_frame_texture("idle", i).get_image().get_used_rect())
			real = used if real.size == Vector2.ZERO else real.merge(used)
		check(HeroSprites.idle_bounds(hero_id) == real,
			"idle_bounds manifest == real: " + hero_id)
	var plate: Texture2D = UiKit.kit_texture("botao-principal-batalhar")
	check(plate != null and plate.get_height() <= 128,
		"placa ui-kit importada <= 128 px de altura (%d)"
		% (plate.get_height() if plate != null else -1))
	for kit_name in ["botao-batalha-atacar", "botao-batalha-defender",
			"botao-batalha-especial", "botao-batalha-ultimate",
			"botao-fugir", "aba-inicio-ativa", "aba-equipe-ativa"]:
		for state in ["normal", "pressed", "disabled"]:
			UiKit.kit_texture(String(kit_name), String(state))
	check(UiKit.kit_cache_count() <= UiKit.MAX_KIT_CACHE,
		"cache ui-kit respeita teto (%d <= %d)"
		% [UiKit.kit_cache_count(), UiKit.MAX_KIT_CACHE])
