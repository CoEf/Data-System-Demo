class_name GameUI
extends CanvasLayer

## 게임 UI 총괄. 창 열기/닫기 입력, 커서 아이템 표시,
## 커서에 아이템을 든 채 UI 밖을 좌클릭하면 월드 드롭을 요청한다.

@onready var _health_bar: ProgressBar = %HealthBar
@onready var _gold_label: Label = %GoldLabel
@onready var _inventory_screen: InventoryScreen = %InventoryScreen
@onready var _shop_window: ShopWindow = %ShopWindow
@onready var _quest_journal: QuestJournal = %QuestJournal
@onready var _crafting_window: CraftingWindow = %CraftingWindow
@onready var _storage_window: StorageWindow = %StorageWindow
@onready var _cursor_item: Control = %CursorItem
@onready var _cursor_icon: TextureRect = %CursorIcon
@onready var _cursor_count: Label = %CursorCount
@onready var _status_label: Label = %StatusLabel
@onready var _dungeon_label: Label = %DungeonLabel
@onready var _boss_bar: VBoxContainer = %BossBar
@onready var _boss_name_label: Label = %BossNameLabel
@onready var _boss_health_bar: ProgressBar = %BossHealthBar

var _status_tween: Tween


func _ready() -> void:
	Items.cursor_changed.connect(_refresh_cursor)
	Items.gold_changed.connect(_refresh_gold)
	Items.shop_requested.connect(open_shop)
	Saves.saved.connect(func() -> void: show_status("저장 완료"))
	Saves.loaded.connect(func() -> void:
		# 로드로 사라진 보관함 등을 참조하지 않도록 창을 모두 닫는다.
		_close_all()
		show_status("불러오기 완료"))
	Quests.quest_completed.connect(_on_quest_completed)
	Builds.storage_requested.connect(_on_storage_requested)
	Builds.crafting_requested.connect(_on_crafting_requested)
	Dungeons.dungeon_started.connect(func(dungeon_name: String) -> void:
		_dungeon_label.visible = true
		show_status(dungeon_name + " 입장"))
	Dungeons.wave_changed.connect(func(current: int, total: int) -> void:
		var progress := "준비..." if current == 0 else "웨이브 %d / %d" % [current, total]
		_dungeon_label.text = "%s — %s" % [Dungeons.dungeon_name(), progress])
	Dungeons.dungeon_cleared.connect(func() -> void:
		_dungeon_label.text = Dungeons.dungeon_name() + " — 클리어!"
		show_status("던전 클리어! 보상을 챙기세요"))
	Dungeons.dungeon_ended.connect(func() -> void: _dungeon_label.visible = false)
	_refresh_cursor()
	_refresh_gold(Items.gold)


func _process(_delta: float) -> void:
	if _cursor_item.visible:
		_cursor_item.position = _cursor_item.get_viewport().get_mouse_position() + Vector2(10, 10)
	_refresh_boss_bar()


## 살아 있는 보스가 있으면 상단에 체력 바를 띄운다.
func _refresh_boss_bar() -> void:
	var boss := get_tree().get_first_node_in_group("boss")
	var alive := boss != null and not boss.is_queued_for_deletion()
	_boss_bar.visible = alive
	if not alive:
		return
	_boss_name_label.text = str(boss.call("boss_name"))
	_boss_health_bar.max_value = float(boss.get("max_health"))
	_boss_health_bar.value = float(boss.get("health"))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		_toggle_inventory()
		_handled()
		return
	if event.is_action_pressed("toggle_quest_journal"):
		_quest_journal.visible = not _quest_journal.visible
		_sync_state()
		_handled()
		return
	if event.is_action_pressed("toggle_crafting"):
		if _crafting_window.visible:
			_crafting_window.visible = false
		else:
			_crafting_window.open("hand")
		_sync_state()
		_handled()
		return
	if event.is_action_pressed("ui_cancel") and Items.ui_open:
		_close_all()
		_handled()
		return
	for i in Items.HOTBAR_SIZE:
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			Items.selected_hotbar = i
			_handled()
			return
	# 커서에 아이템을 든 채 슬롯/창 밖을 좌클릭 → 월드에 버리기.
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		if Items.cursor != null:
			Items.drop_cursor()
			_handled()


func set_health(current: int, max_health: int) -> void:
	_health_bar.max_value = max_health
	_health_bar.value = current


func open_shop(stock: Array[StringName]) -> void:
	_shop_window.setup(stock)
	_shop_window.visible = true
	_inventory_screen.visible = true
	_sync_state()


func _toggle_inventory() -> void:
	if _inventory_screen.visible:
		_close_all()
	else:
		_inventory_screen.visible = true
		_sync_state()


func _on_storage_requested(storage: Inventory, title: String) -> void:
	_storage_window.open(storage, title)
	_inventory_screen.visible = true
	_sync_state()


func _on_crafting_requested(station: String) -> void:
	_crafting_window.open(station)
	_sync_state()


func _close_all() -> void:
	_inventory_screen.visible = false
	_shop_window.visible = false
	_quest_journal.visible = false
	_crafting_window.visible = false
	_storage_window.close()
	_sync_state()


func _sync_state() -> void:
	Items.ui_open = (
			_inventory_screen.visible
			or _shop_window.visible
			or _quest_journal.visible
			or _crafting_window.visible
			or _storage_window.visible
	)
	Items.shop_open = _shop_window.visible
	if not _shop_window.visible:
		Items.shop_discount = 0.0


func _refresh_cursor() -> void:
	var stack := Items.cursor
	_cursor_item.visible = stack != null
	if stack == null:
		return
	_cursor_icon.texture = stack.icon()
	_cursor_count.text = str(stack.count) if stack.count > 1 else ""


func _refresh_gold(gold: int) -> void:
	_gold_label.text = "%d G" % gold


## 화면 상단 중앙에 잠시 떴다 사라지는 알림.
func show_status(text: String) -> void:
	if _status_tween != null and _status_tween.is_valid():
		_status_tween.kill()
	_status_label.text = text
	_status_label.modulate = Color.WHITE
	_status_tween = create_tween()
	_status_tween.tween_interval(1.2)
	_status_tween.tween_property(_status_label, "modulate:a", 0.0, 0.8)


func _on_quest_completed(quest_id: StringName) -> void:
	var entity := GameDB.get_entity(quest_id)
	var quest_name := entity.display_name if entity != null else String(quest_id)
	show_status("퀘스트 완료: " + quest_name)


func _handled() -> void:
	get_viewport().set_input_as_handled()
