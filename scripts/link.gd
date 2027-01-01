extends Node

# One friend, one authoritative host. Only the host advances gameplay.
# SteamNetworkingMessages uses an ordered reliable channel for input edges
# and a separate, lossy channel for frequent absolute state snapshots.
signal changed
signal received(packet: Array)
signal dropped(reason: String)
const VERSION := "dp-pump-04"
const CHANNEL := 18462
const TIMEOUT := 14000
var api
var available := false
var hosting := false
var lobby := 0
var peer_id := 0
var peer_name := ""
var connected := false
var pending := false
var message := ""
var me := 0
var last_packet := 0
var last_hello := 0
var probe: ENetMultiplayerPeer
var local_id := 0
var accepting := true
var requested := 0

func _ready():
	if not Engine.has_singleton("Steam") or "--offline" in OS.get_cmdline_user_args():
		return
	api = Engine.get_singleton("Steam")
	var app := int(ProjectSettings.get_setting("doppelpuls/steam_app_id", 480))
	var result: Dictionary = api.steamInitEx(app, false)
	if result.get("status", -1) != 0:
		message = "Steam offline · Steam starten und Spiel neu öffnen."
		return
	available = api.loggedOn()
	if not available:
		return
	me = api.getSteamID()
	api.initRelayNetworkAccess()
	api.lobby_created.connect(_created)
	api.lobby_joined.connect(_joined)
	api.lobby_chat_update.connect(_members)
	api.join_requested.connect(_requested)
	api.network_messages_session_request.connect(_session)
	api.network_messages_session_failed.connect(_failed)
	api.lobby_kicked.connect(_kicked)
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	var ix := args.find("+connect_lobby")
	if ix >= 0 and ix+1 < args.size():
		call_deferred("_requested", int(args[ix+1]), 0)

func host():
	if not available or pending or lobby: return
	hosting = true
	_begin("Erstelle Steam-Lobby …")
	api.createLobby(1, 2) # Friends only

func join(id: int):
	if not available or id <= 0 or pending or lobby: return
	hosting = false
	requested = id
	_begin("Verbinde mit Steam …")
	api.joinLobby(id)

func _begin(label: String):
	pending = true
	last_packet = Time.get_ticks_msec()
	message = label
	changed.emit()

func _requested(id: int, _sender: int):
	if accepting and available and not connected:
		leave()
		join(id)

func _created(result: int, id: int):
	if not hosting or not pending:
		if result == 1 and id != lobby: api.leaveLobby(id)
		return
	if result != 1:
		_drop("Steam konnte keine Lobby erstellen.")
		return
	lobby = id
	api.setLobbyData(id, "doppelpuls", VERSION)
	pending = false
	message = "Lade einen Freund ein oder teile die Lobby-ID."
	changed.emit()

func _joined(id: int, _perms: int, _locked: bool, result: int):
	if hosting and (id == lobby or pending): return
	if id != requested or not pending:
		if result == 1 and id != lobby: api.leaveLobby(id)
		return
	if result != 1:
		_drop("Beitritt fehlgeschlagen. Ist die Lobby noch frei?")
		return
	lobby = id
	if api.getLobbyData(id, "doppelpuls") != VERSION or api.getLobbyOwner(id) == me:
		_drop("Das ist keine passende Doppelpuls-Lobby.")
		return
	_set_peer(api.getLobbyOwner(id))

func _members(id: int, who: int, _by: int, state: int):
	if id != lobby: return
	if state & 30 and who in [me, peer_id]:
		_drop("Die andere Person hat die Lobby verlassen.")
	elif hosting and state & 1 and who != me and not peer_id:
		_set_peer(who)

func _set_peer(id: int):
	if id == 0 or peer_id != 0: return
	peer_id = id
	peer_name = api.getFriendPersonaName(id)
	_begin("Synchronisiere mit " + peer_name + " …")
	api.acceptSessionWithUser(id)
	last_hello = -2000

func _session(id: int):
	if hosting and lobby and not peer_id:
		for i in api.getNumLobbyMembers(lobby):
			if api.getLobbyMemberByIndex(lobby,i) == id and id != me:
				_set_peer(id)
	if peer_id and id == peer_id:
		api.acceptSessionWithUser(id)

func _failed(_reason, id, _state, _debug):
	if id == peer_id and peer_id: _drop("Steam-Verbindung fehlgeschlagen.")

func _kicked(id, _admin, _why):
	if id == lobby: _drop("Lobby geschlossen.")

func invite():
	if available and hosting and lobby:
		api.activateGameOverlayInviteDialog(lobby)

func leave():
	if probe:
		probe.close()
		probe = null
	elif available:
		if peer_id: api.closeSessionWithUser(peer_id)
		if lobby: api.leaveLobby(lobby)
	requested = 0
	peer_id = 0
	peer_name = ""
	lobby = 0
	connected = false
	pending = false
	hosting = false
	message = ""

func _drop(reason: String):
	leave()
	message = reason
	dropped.emit(reason)

func send(packet: Array, reliable := true):
	if peer_id == 0: return
	var bytes := JSON.stringify(packet).to_utf8_buffer()
	if probe:
		probe.set_target_peer(peer_id)
		probe.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
		probe.put_packet(bytes)
	elif available:
		api.sendMessageToUser(peer_id, bytes, 8 if reliable else 0, CHANNEL if reliable else CHANNEL+1)

func _decode(bytes: PackedByteArray):
	if bytes.size() > 2048: return
	var p = JSON.parse_string(bytes.get_string_from_utf8())
	if not p is Array or p.size() < 1 or not p[0] is String: return
	if p[0] in ["hello","ack"]:
		if p.size() != 3 or p[1] != VERSION or p[2] != str(lobby): return
		last_packet = Time.get_ticks_msec()
		if p[0] == "hello": send(["ack",VERSION,str(lobby)])
		if not connected:
			connected = true
			pending = false
			message = "Verbunden mit " + peer_name
			changed.emit()
		return
	if not connected: return
	for i in range(1,p.size()):
		if not p[i] is float or not is_finite(p[i]) or absf(p[i]) > 1e9: return
	last_packet = Time.get_ticks_msec()
	received.emit(p)

func _process(_delta):
	if available:
		api.run_callbacks()
	if probe:
		probe.poll()
		while probe and probe.get_available_packet_count() > 0:
			_decode(probe.get_packet())
	elif available and peer_id:
		for channel in [CHANNEL, CHANNEL+1]:
			for packet in api.receiveMessagesOnChannel(channel,32):
				var sender = packet.get("identity",packet.get("steam_id",0))
				if sender is Dictionary: sender = sender.get("steam_id",0)
				if int(sender) == peer_id and peer_id and packet.get("payload") is PackedByteArray:
					_decode(packet.payload)
	var now := Time.get_ticks_msec()
	if peer_id and now-last_hello > (3000 if connected else 800):
		last_hello = now
		send(["hello",VERSION,str(lobby)])
	if (peer_id or pending) and now-last_packet > TIMEOUT:
		_drop("Keine Antwort. Prüft eure Verbindung.")

# Automated local integration test. Only opened by the explicit test harness.
func loopback(server: bool, port: int):
	hosting = server
	probe = ENetMultiplayerPeer.new()
	if server: probe.set_bind_ip("127.0.0.1")
	var err := probe.create_server(port,1) if server else probe.create_client("127.0.0.1",port)
	assert(err == OK)
	probe.peer_connected.connect(func(id):
		peer_id = id
		peer_name = "Loopback"
		last_packet = Time.get_ticks_msec()
		last_hello = -2000)
	probe.peer_disconnected.connect(func(_id): _drop("Test beendet."))

func _exit_tree():
	leave()


