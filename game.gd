extends Control
const CROPS = {"Milho":{"cost":5,"time":20,"reward":12,"color":Color("f5d547")},"Trigo":{"cost":4,"time":12,"reward":9,"color":Color("dfb85b")},"Tomate":{"cost":8,"time":35,"reward":20,"color":Color("ed5145")},"Cenoura":{"cost":6,"time":25,"reward":15,"color":Color("f58a32")}}
var plots = {}
var coins = 50
var xp = 0
var selected = "Milho"
var status_label: Label
var message_label: Label
var farm: FarmCanvas
func _ready():
 load_game()
 var bg = ColorRect.new()
 bg.color = Color("eaf4d4")
 bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(bg)
 var layout = VBoxContainer.new()
 layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 layout.add_theme_constant_override("separation", 12)
 add_child(layout)
 var title = Label.new()
 title.text = "🌱 Minha Fazendinha"
 title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 title.add_theme_font_size_override("font_size", 36)
 layout.add_child(title)
 status_label = Label.new()
 status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 status_label.add_theme_font_size_override("font_size", 28)
 layout.add_child(status_label)
 farm = FarmCanvas.new()
 farm.game = self
 farm.size_flags_vertical = Control.SIZE_EXPAND_FILL
 layout.add_child(farm)
 message_label = Label.new()
 message_label.text = "Escolha uma semente e toque em um terreno."
 message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 layout.add_child(message_label)
 var row = GridContainer.new()
 row.columns = 2
 layout.add_child(row)
 for crop in CROPS:
  var b = Button.new()
  b.text = "%s • %d moedas" % [crop,CROPS[crop].cost]
  b.custom_minimum_size = Vector2(0,85)
  b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  b.pressed.connect(choose.bind(crop))
  row.add_child(b)
 var timer = Timer.new()
 timer.wait_time = 1
 timer.autostart = true
 timer.timeout.connect(refresh)
 add_child(timer)
 refresh()
func choose(crop):
 selected = crop
 message_label.text = "%s selecionado. Toque no terreno para plantar." % crop
func tap_plot(key):
 if plots.has(key):
  var p = plots[key]
  var crop = CROPS[p.crop]
  var left = int(p.end - Time.get_unix_time_from_system())
  if left > 0:
   message_label.text = "%s: faltam %d segundos." % [p.crop,left]
  else:
   coins += crop.reward
   xp += 10
   message_label.text = "Colheita! +%d moedas e +10 XP." % crop.reward
   plots.erase(key)
   save_game()
 elif coins >= CROPS[selected].cost:
  coins -= CROPS[selected].cost
  plots[key] = {"crop":selected,"end":Time.get_unix_time_from_system()+CROPS[selected].time}
  message_label.text = "%s plantado!" % selected
  save_game()
 else:
  message_label.text = "Moedas insuficientes. Colha suas plantações!"
 refresh()
func refresh():
 status_label.text = "🪙 %d moedas    ⭐ Nível %d (%d XP)" % [coins,1+int(xp/50),xp%50]
 if farm: farm.queue_redraw()
func save_game():
 var f = FileAccess.open("user://fazenda.json",FileAccess.WRITE)
 if f: f.store_string(JSON.stringify({"coins":coins,"xp":xp,"plots":plots}))
func load_game():
 if not FileAccess.file_exists("user://fazenda.json"): return
 var f = FileAccess.open("user://fazenda.json",FileAccess.READ)
 if not f: return
 var data = JSON.parse_string(f.get_as_text())
 if data is Dictionary:
  coins = int(data.get("coins",50))
  xp = int(data.get("xp",0))
  plots = data.get("plots",{})
class FarmCanvas extends Control:
 var game
 func center_tile(x,y):
  return Vector2(size.x/2+(x-y)*52, 100+(x+y)*27)
 func _draw():
  draw_rect(Rect2(Vector2.ZERO,size),Color("91c66a"))
  for x in range(5):
   for y in range(5):
    var c = center_tile(x,y)
    var poly = PackedVector2Array([c+Vector2(0,-25),c+Vector2(50,0),c+Vector2(0,25),c+Vector2(-50,0)])
    var key = "%d,%d" % [x,y]
    draw_colored_polygon(poly,Color("9b683f") if game.plots.has(key) else Color("b78750"))
    draw_polyline(PackedVector2Array([poly[0],poly[1],poly[2],poly[3],poly[0]]),Color("754b30"),2)
    if game.plots.has(key):
     var p = game.plots[key]
     var crop = CROPS[p.crop]
     var ready = Time.get_unix_time_from_system() >= p.end
     var h = 45 if ready else 22
     draw_line(c+Vector2(0,8),c+Vector2(0,-h),Color("39813b"),5)
     draw_line(c,c+Vector2(-15,-15),Color("39813b"),4)
     draw_line(c+Vector2(0,-5),c+Vector2(15,-22),Color("39813b"),4)
     draw_circle(c+Vector2(0,-h),12 if ready else 6,crop.color)
 func _gui_input(event):
  if event is InputEventScreenTouch or event is InputEventMouseButton: accept_event()
  if event is InputEventScreenTouch and event.pressed:
   select_tile(event.position)
  elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
   select_tile(event.position)
 func select_tile(pos):
  for x in range(5):
   for y in range(5):
    var d = pos-center_tile(x,y)
    if abs(d.x)/50.0+abs(d.y)/25.0 <= 1.0:
     game.tap_plot("%d,%d" % [x,y])
     return
