extends Node

const TILE_SIZE = 16

var game_root: Node = null

var game_session: Node = null

var state_manager: Node = null
var ui_manager: Node = null
var dialog_manager: Node = null
var overworld_manager: Node = null
var world_manager: Node = null
var crisis_manager: Node = null
var input_manager: Node = null
var cursor_manager: Node = null
var ai_manager: Node = null
var time_manager: Node = null
var noise_manager: Node = null
var door_manager: Node = null
var reaction_manager: Node = null
var map_manager: Node = null
var bark_manager: Node = null

var selected_char: Creature = null
var focus_char: Creature = null

var timer: int
