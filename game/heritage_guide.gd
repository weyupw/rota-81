extends Node
## Offline, location-triggered narration with sentence-aligned subtitles.
var game: Node3D
var entries: Dictionary = {}
var photos: Array = []
var speaker: AudioStreamPlayer
var subtitle: Label
var subtitle_panel: PanelContainer
var gallery: PanelContainer
var picture: TextureRect
var photo_caption: Label
var photo_title: Label
var gallery_photos: Array = []
var gallery_index := 0
var gallery_id := ""
var active_id := ""
var captions: Array = []
var heard: Dictionary = {}
var enabled := true
var manual_pause := false
var elapsed := 0.0
var halted := false
var silent := false # Subtitle-only tour when the optional voice files are absent.
var scan_time := 0.0
var play_count := 0
var zoom := 1.0

func setup(owner_game: Node3D) -> void:
	game=owner_game
	for entry in JSON.parse_string(FileAccess.get_file_as_string("res://narration.json")):
		entries[entry.id]=entry
	if FileAccess.file_exists("res://assets/heritage/manifest.json"):
		photos=JSON.parse_string(FileAccess.get_file_as_string("res://assets/heritage/manifest.json"))
	speaker=AudioStreamPlayer.new()
	speaker.volume_db=-5
	add_child(speaker)
	speaker.finished.connect(func(): active_id=""; subtitle_panel.hide())
	var layer := CanvasLayer.new()
	layer.layer=8
	add_child(layer)
	subtitle_panel=PanelContainer.new()
	layer.add_child(subtitle_panel)
	subtitle_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle_panel.offset_left=-360
	subtitle_panel.offset_right=360
	subtitle_panel.offset_top=-182
	subtitle_panel.offset_bottom=-106
	subtitle_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color=Color(0.035,0.04,0.045,0.90)
	style.content_margin_left=18; style.content_margin_right=18
	style.content_margin_top=10; style.content_margin_bottom=10
	style.corner_radius_top_left=8; style.corner_radius_top_right=8
	subtitle_panel.add_theme_stylebox_override("panel",style)
	subtitle=Label.new()
	subtitle.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size",18)
	subtitle_panel.add_child(subtitle)
	subtitle_panel.hide()
	build_gallery(layer)

func stop_index(id: String) -> int:
	for i in range(game.world.stops.size()):
		if game.world.stops[i].id==id: return i
	return -1

func location_id(position: Vector3) -> String:
	# Being inside a hall takes priority over the more distant information board.
	for room in game.world.landmarks.interiors:
		var root: Node3D=room.root
		var local: Vector3=root.to_local(position)
		if absf(local.x)<room.width/2 and absf(local.z)<room.depth/2+3 and local.y>-2 and local.y<50:
			return str(room.id)
	var nearest_id := ""
	var distance := 32.0
	for stop in game.world.stops:
		if not entries.has(stop.id): continue
		var d: float=Vector2(position.x,position.z).distance_to(Vector2(stop.position.x,stop.position.z))
		if d<distance:
			distance=d
			nearest_id=stop.id
	return nearest_id

func play_location(id: String,force: bool=false) -> bool:
	if not entries.has(id) or (heard.has(id) and not force): return false
	var path := "res://assets/narration/"+id+".mp3"
	var stream: AudioStreamMP3
	if FileAccess.file_exists(path):
		stream=AudioStreamMP3.new()
		stream.data=FileAccess.get_file_as_bytes(path)
		if stream.get_length()<1.0: stream=null
	speaker.stop()
	silent=stream==null
	speaker.stream=stream
	speaker.stream_paused=false
	manual_pause=false
	active_id=id
	heard[id]=true
	elapsed=0
	captions=JSON.parse_string(FileAccess.get_file_as_string("res://assets/narration/"+id+".json"))
	if not silent: speaker.play()
	play_count+=1
	return true

func narration_length() -> float:
	if not silent and speaker.stream!=null: return speaker.stream.get_length()
	return 0.0 if captions.is_empty() else float(captions[-1].end)

func toggle() -> void:
	if active_id!="":
		manual_pause=not manual_pause
		game.notify("Anlatım duraklatıldı · N ile sürdür" if manual_pause else "Anlatım sürüyor")
	else:
		var id := location_id(game.player.global_position)
		if id!="": play_location(id,true)
		else: game.notify("Tarihî bir yapıya yaklaş; anlatım otomatik başlar.")

func update_playback_state() -> void:
	halted=manual_pause or not enabled or not game.audio_enabled or (game.paused and not gallery.visible)
	speaker.stream_paused=halted

func _process(delta: float) -> void:
	if game==null or game.camera==null: return
	update_playback_state()
	if not game.self_test and not game.capture_test and enabled and game.audio_enabled and not game.paused and not game.driving:
		scan_time-=delta
		if scan_time<=0:
			scan_time=0.4
			var id := location_id(game.player.global_position)
			if id!="" and not heard.has(id) and active_id=="": play_location(id)
			elif id=="" and active_id!="":
				var index := stop_index(active_id)
				if index>=0:
					var p: Vector3=game.world.stops[index].position
					if Vector2(game.player.position.x-p.x,game.player.position.z-p.z).length()>170:
						speaker.stop(); active_id=""
	if active_id=="" or halted or (not silent and not speaker.playing):
		subtitle_panel.hide()
		return
	if silent:
		elapsed+=delta
		if elapsed>narration_length():
			active_id=""
			subtitle_panel.hide()
			return
	else: elapsed=speaker.get_playback_position()
	var line := ""
	for sentence in captions:
		if elapsed>=sentence.start and elapsed<sentence.end:
			line=sentence.text
			break
	subtitle.text=entries[active_id].title+"  ·  N duraklat\n"+line
	subtitle_panel.visible=not line.is_empty() and not gallery.visible
	if gallery.visible:
		photo_caption.text=photo_credit()+"\n\n"+line

func build_gallery(layer: CanvasLayer) -> void:
	gallery=PanelContainer.new()
	layer.add_child(gallery)
	gallery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color=Color("101519")
	style.content_margin_left=24; style.content_margin_right=24
	style.content_margin_top=16; style.content_margin_bottom=18
	gallery.add_theme_stylebox_override("panel",style)
	var column := VBoxContainer.new()
	gallery.add_child(column)
	var row := HBoxContainer.new()
	column.add_child(row)
	photo_title=Label.new()
	photo_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	photo_title.add_theme_font_size_override("font_size",22)
	row.add_child(photo_title)
	var close := Button.new(); close.text="Geziye dön · Esc"
	close.pressed.connect(close_gallery); row.add_child(close)
	var clip := Control.new()
	clip.size_flags_vertical=Control.SIZE_EXPAND_FILL
	clip.clip_contents=true
	column.add_child(clip)
	picture=TextureRect.new()
	clip.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter=Control.MOUSE_FILTER_PASS
	picture.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP: set_zoom(zoom+0.2)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: set_zoom(zoom-0.2)
		if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and zoom>1:
			picture.position+=event.relative
	)
	photo_caption=Label.new()
	photo_caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	photo_caption.custom_minimum_size.y=94
	photo_caption.add_theme_font_size_override("font_size",15)
	column.add_child(photo_caption)
	var buttons := HBoxContainer.new(); column.add_child(buttons)
	for spec in [["← Önceki",func(): change_photo(-1)],["Sonraki →",func(): change_photo(1)],["Yakınlaştır +",func(): set_zoom(zoom+0.25)],["Sığdır",func(): set_zoom(1.0)],["Anlat / baştan dinle",func(): play_location(gallery_id,true)],["Duraklat / sürdür",toggle]]:
		var button := Button.new(); button.text=spec[0]; button.custom_minimum_size.y=40
		button.pressed.connect(spec[1]); buttons.add_child(button)
	gallery.hide()

func set_zoom(value: float) -> void:
	zoom=clampf(value,1,4)
	picture.scale=Vector2.ONE*zoom
	picture.position=picture.size*(1.0-zoom)*0.5

func open_gallery(id: String) -> void:
	gallery_photos=photos.filter(func(item): return item.id==id)
	if gallery_photos.is_empty():
		game.notify("Bu yapı için fotoğraf henüz eklenmedi."); return
	gallery_id=id; gallery_index=0
	game.paused=true; game.panel.hide()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	gallery.show()
	change_photo(0)
	if active_id!=id and enabled and game.audio_enabled: play_location(id,true)

func change_photo(direction: int) -> void:
	if gallery_photos.is_empty(): return
	gallery_index=posmod(gallery_index+direction,gallery_photos.size())
	var item: Dictionary=gallery_photos[gallery_index]
	var bitmap := Image.load_from_file(item.file)
	picture.texture=ImageTexture.create_from_image(bitmap)
	set_zoom(1.0)
	photo_title.text=entries[gallery_id].title+" · Gerçek fotoğraf · %d / %d"%[gallery_index+1,gallery_photos.size()]
	photo_caption.text=photo_credit()

func photo_credit() -> String:
	if gallery_photos.is_empty(): return ""
	var item: Dictionary=gallery_photos[gallery_index]
	return "%s · %s · %s · %s\n%s\n%s"%[item.view,item.author,item.license,item.date,item.source,item.license_url]

func close_gallery() -> void:
	gallery.hide()
	game.resume()

func _input(event: InputEvent) -> void:
	if not gallery.visible: return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE: close_gallery()
			KEY_LEFT: change_photo(-1)
			KEY_RIGHT: change_photo(1)
			KEY_N: toggle()
			_: return
		get_viewport().set_input_as_handled()
