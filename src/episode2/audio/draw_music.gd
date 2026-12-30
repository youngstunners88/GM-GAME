class_name Ep2DrawMusic
extends RefCounted
const TRACK := "res://src/episode2/extras/audio/music/06_28_remastered.mp3"
const LAKE_TRACK := "res://src/episode2/extras/audio/music/gm_laker2.mp3"
static var token: int = -1
## Held so the ride song is in the resource cache before the trail starts it (load() then returns the cached stream at once).
static var _warm: Array = []
static func warm_trail() -> void:
 if _warm.is_empty() and ResourceLoader.exists(TRACK): _warm.append(load(TRACK))
static var lake_token: int = -1
static func begin(owner: Node) -> void:
 finish_lake(owner)
 if token >= 0: return
 var am: Node = owner.get_node_or_null("/root/AudioManager")
 if am != null: token = am.push_music_override(TRACK)
static func finish(owner: Node) -> void:
 if token < 0: return
 var am: Node = owner.get_node_or_null("/root/AudioManager")
 if am != null: am.release_music_override_faded(token,0.6)
 token = -1
const TOWN_TRACK := "res://src/episode2/extras/audio/music/gm_town.mp3"
const RIDE_THEME := "res://src/episode2/extras/music/ep2_auction_ride_theme.ogg"
## True from the whistle for the horse at the lake (on the way to the auction) until another region takes the music.
static var auction_ride: bool = false
## The theme once, then straight into the two town songs, alternating.
static func begin_auction_ride(owner: Node) -> void:
 if auction_ride: return
 var am: Node=owner.get_node_or_null("/root/AudioManager")
 if am == null: return
 auction_ride=true
 am.play_region_intro(RIDE_THEME,[WoodsQuadChamber.TOWN_MUSIC,TOWN_TRACK],5.0,8.0,5.0)
static func _region(owner: Node, tracks: Array) -> void:
 auction_ride=false
 var am: Node=owner.get_node_or_null("/root/AudioManager")
 if am != null:am.play_region_score(tracks,8.0)
static func begin_town(owner: Node) -> void:
 _region(owner,[WoodsQuadChamber.TOWN_MUSIC,TOWN_TRACK])
static func begin_trail(owner: Node) -> void:
 token=-1
 lake_token=-1
 _region(owner,[TRACK])
static func begin_lake(owner: Node) -> void:
 token=-1
 lake_token=0
 _region(owner,[LAKE_TRACK])
## The river battle belongs to the lake: its song plays on until he has mounted the horse again.
static func keep_lake(owner: Node) -> void:
 if not auction_ride: begin_lake(owner)
## Away from the lake: its song gives way to the two town songs, turn about. The ride to the auction keeps its own theme.
static func leave_lake(owner: Node) -> void:
 token=-1
 lake_token=-1
 if not auction_ride: begin_town(owner)
static func finish_lake(_owner: Node) -> void:
 lake_token=-1
