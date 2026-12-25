extends RefCounted

class_name LiveInputContract

const CAMERA_ORBIT_BUTTON := MOUSE_BUTTON_LEFT
const CAMERA_PAN_BUTTON := MOUSE_BUTTON_RIGHT
const CAMERA_ZOOM_BUTTONS := [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]

# This is the public shell-control authority. Runtime input routing and every
# user-facing helper resolve bindings from these stable semantic IDs.
const CAMERA_CONTROL_SPECS := {
	"camera_orbit": {"button": CAMERA_ORBIT_BUTTON, "display": "Left Drag", "helper": "Rotate camera", "gesture": "Drag orbit", "context": "live_camera", "public": true},
	"camera_pan": {"button": CAMERA_PAN_BUTTON, "display": "Right Drag", "helper": "Translate camera", "gesture": "Right-drag pan", "context": "live_camera", "public": true},
	"camera_zoom": {"buttons": CAMERA_ZOOM_BUTTONS, "display": "Wheel", "helper": "Zoom", "gesture": "Wheel zoom", "context": "live_camera", "public": true},
}

const ACTION_SPECS := {
	# Play-only keys that Explore answers with a short reason and nothing else.
	# Space must never discard an Explore object. Shift stays silent there, so
	# Shift+= zooms without a complaint about soft drop.
	"explorer_reject_hold": {"id": "hold", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_C], "display_key": KEY_C, "context": "explorer"},
	"explorer_reject_hard_drop": {"id": "hard_drop", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_SPACE], "display_key": KEY_SPACE, "context": "explorer"},
	"explorer_move_x_neg": {"id": "move_x_neg", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_LEFT, KEY_A], "display_key": KEY_A, "context": "explorer"},
	"explorer_move_x_pos": {"id": "move_x_pos", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_RIGHT, KEY_D], "display_key": KEY_D, "context": "explorer"},
	"explorer_move_z_neg": {"id": "move_z_neg", "board_contexts": ["E3", "E4"], "keys": [KEY_UP, KEY_W], "display_key": KEY_W, "context": "explorer"},
	"explorer_move_z_pos": {"id": "move_z_pos", "board_contexts": ["E3", "E4"], "keys": [KEY_DOWN, KEY_S], "display_key": KEY_S, "context": "explorer"},
	# Explore 2D's one-handed rotation aliases, the same signs as Play 2D:
	# W/Up positive, S/Down negative. Y moves with Z/X in every dimension.
	"explorer_2d_rotate_xy_neg": {"id": "rotate_xy_neg", "board_contexts": ["E2"], "keys": [KEY_S, KEY_DOWN], "display_key": KEY_S, "context": "explorer"},
	"explorer_2d_rotate_xy_pos": {"id": "rotate_xy_pos", "board_contexts": ["E2"], "keys": [KEY_W, KEY_UP], "display_key": KEY_W, "context": "explorer"},
	"explorer_move_w_neg": {"id": "move_w_neg", "board_contexts": ["E4"], "keys": [KEY_Q], "display_key": KEY_Q, "context": "explorer"},
	"explorer_move_w_pos": {"id": "move_w_pos", "board_contexts": ["E4"], "keys": [KEY_E], "display_key": KEY_E, "context": "explorer"},
	"explorer_move_y_neg": {"id": "move_y_neg", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_Z], "display_key": KEY_Z, "context": "explorer"},
	"explorer_move_y_pos": {"id": "move_y_pos", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_X], "display_key": KEY_X, "context": "explorer"},
	"explorer_retry": {"id": "retry", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_BACKSPACE], "display_key": KEY_BACKSPACE, "context": "explorer"},
	"explorer_reset_view": {"id": "view_reset", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_0], "display_key": KEY_0, "context": "explorer"},
	"explorer_camera_pitch_up": {"id": "look_pitch_up", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_I], "display_key": KEY_I, "context": "explorer"},
	"explorer_camera_pitch_down": {"id": "look_pitch_down", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_K], "display_key": KEY_K, "context": "explorer"},
	"explorer_camera_yaw_left": {"id": "look_yaw_left", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_O], "display_key": KEY_O, "context": "explorer"},
	"explorer_camera_yaw_right": {"id": "look_yaw_right", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_L], "display_key": KEY_L, "context": "explorer"},
	"explorer_camera_zoom_in": {"id": "zoom_in", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD], "display_key": KEY_EQUAL, "context": "explorer"},
	"explorer_camera_zoom_out": {"id": "zoom_out", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_MINUS, KEY_KP_SUBTRACT], "display_key": KEY_MINUS, "context": "explorer"},
	"explorer_view_xz_neg": {"id": "basis_xz_neg", "board_contexts": ["E3", "E4"], "keys": [KEY_1], "display_key": KEY_1, "context": "explorer", "exact": true},
	"explorer_view_xz_pos": {"id": "basis_xz_pos", "board_contexts": ["E3", "E4"], "keys": [KEY_2], "display_key": KEY_2, "context": "explorer", "exact": true},
	"explorer_view_xw_neg": {"id": "basis_xw_neg", "board_contexts": ["E4"], "keys": [KEY_3], "display_key": KEY_3, "context": "explorer", "exact": true},
	"explorer_view_xw_pos": {"id": "basis_xw_pos", "board_contexts": ["E4"], "keys": [KEY_4], "display_key": KEY_4, "context": "explorer", "exact": true},
	"explorer_view_zw_neg": {"id": "basis_zw_neg", "board_contexts": ["E4"], "keys": [KEY_5], "display_key": KEY_5, "context": "explorer", "exact": true},
	"explorer_view_zw_pos": {"id": "basis_zw_pos", "board_contexts": ["E4"], "keys": [KEY_6], "display_key": KEY_6, "context": "explorer", "exact": true},
	"explorer_rotate_xy_neg": {"id": "rotate_xy_neg", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_R], "display_key": KEY_R, "context": "explorer"},
	"explorer_rotate_xy_pos": {"id": "rotate_xy_pos", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_T], "display_key": KEY_T, "context": "explorer"},
	"explorer_rotate_xz_neg": {"id": "rotate_xz_neg", "board_contexts": ["E3", "E4"], "keys": [KEY_F], "display_key": KEY_F, "context": "explorer"},
	"explorer_rotate_xz_pos": {"id": "rotate_xz_pos", "board_contexts": ["E3", "E4"], "keys": [KEY_G], "display_key": KEY_G, "context": "explorer"},
	"explorer_rotate_yz_neg": {"id": "rotate_yz_neg", "board_contexts": ["E3", "E4"], "keys": [KEY_V], "display_key": KEY_V, "context": "explorer"},
	"explorer_rotate_yz_pos": {"id": "rotate_yz_pos", "board_contexts": ["E3", "E4"], "keys": [KEY_B], "display_key": KEY_B, "context": "explorer"},
	"explorer_rotate_xw_neg": {"id": "rotate_xw_neg", "board_contexts": ["E4"], "keys": [KEY_Y], "display_key": KEY_Y, "context": "explorer"},
	"explorer_rotate_xw_pos": {"id": "rotate_xw_pos", "board_contexts": ["E4"], "keys": [KEY_U], "display_key": KEY_U, "context": "explorer"},
	"explorer_rotate_yw_neg": {"id": "rotate_yw_neg", "board_contexts": ["E4"], "keys": [KEY_H], "display_key": KEY_H, "context": "explorer"},
	"explorer_rotate_yw_pos": {"id": "rotate_yw_pos", "board_contexts": ["E4"], "keys": [KEY_J], "display_key": KEY_J, "context": "explorer"},
	"explorer_rotate_zw_neg": {"id": "rotate_zw_neg", "board_contexts": ["E4"], "keys": [KEY_N], "display_key": KEY_N, "context": "explorer"},
	"explorer_rotate_zw_pos": {"id": "rotate_zw_pos", "board_contexts": ["E4"], "keys": [KEY_M], "display_key": KEY_M, "context": "explorer"},
	"explorer_fit_view": {"id": "view_fit", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_9], "display_key": KEY_9, "context": "explorer"},
	"explorer_replace_piece": {"id": "replace", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_ENTER], "display_key": KEY_ENTER, "context": "explorer", "exact": true},
	"explorer_quarter_yaw_left": {"id": "quarter_yaw_left", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_O], "alt": true, "display_key": KEY_O, "exact": true, "context": "explorer"},
	"explorer_quarter_yaw_right": {"id": "quarter_yaw_right", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_L], "alt": true, "display_key": KEY_L, "exact": true, "context": "explorer"},
	"explorer_quarter_pitch_up": {"id": "quarter_pitch_up", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_I], "alt": true, "display_key": KEY_I, "exact": true, "context": "explorer"},
	"explorer_quarter_pitch_down": {"id": "quarter_pitch_down", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_K], "alt": true, "display_key": KEY_K, "exact": true, "context": "explorer"},
	"explorer_view_front": {"id": "view_front", "board_contexts": ["E2"], "keys": [KEY_0], "alt": true, "display_key": KEY_0, "exact": true, "context": "explorer"},
	"explorer_view_back": {"id": "view_back", "board_contexts": ["E2"], "keys": [KEY_9], "alt": true, "display_key": KEY_9, "exact": true, "context": "explorer"},
	"explorer_view_plan": {"id": "view_plan", "board_contexts": ["E3", "E4"], "keys": [KEY_0], "alt": true, "display_key": KEY_0, "exact": true, "context": "explorer"},
	"explorer_view_bottom": {"id": "view_bottom", "board_contexts": ["E3", "E4"], "keys": [KEY_9], "alt": true, "display_key": KEY_9, "exact": true, "context": "explorer"},
	"explorer_pan_left": {"id": "pan_left", "board_contexts": ["E2", "E3"], "keys": [KEY_LEFT], "alt": true, "display_key": KEY_LEFT, "exact": true, "context": "explorer"},
	"explorer_pan_right": {"id": "pan_right", "board_contexts": ["E2", "E3"], "keys": [KEY_RIGHT], "alt": true, "display_key": KEY_RIGHT, "exact": true, "context": "explorer"},
	"explorer_pan_up": {"id": "pan_up", "board_contexts": ["E2", "E3"], "keys": [KEY_UP], "alt": true, "display_key": KEY_UP, "exact": true, "context": "explorer"},
	"explorer_pan_down": {"id": "pan_down", "board_contexts": ["E2", "E3"], "keys": [KEY_DOWN], "alt": true, "display_key": KEY_DOWN, "exact": true, "context": "explorer"},
	"explorer_view_xy_neg": {"id": "basis_xy_neg", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_1], "alt": true, "display_key": KEY_1, "context": "explorer", "exact": true},
	"explorer_view_xy_pos": {"id": "basis_xy_pos", "board_contexts": ["E2", "E3", "E4"], "keys": [KEY_2], "alt": true, "display_key": KEY_2, "context": "explorer", "exact": true},
	"explorer_view_yz_neg": {"id": "basis_yz_neg", "board_contexts": ["E3", "E4"], "keys": [KEY_3], "alt": true, "display_key": KEY_3, "context": "explorer", "exact": true},
	"explorer_view_yz_pos": {"id": "basis_yz_pos", "board_contexts": ["E3", "E4"], "keys": [KEY_4], "alt": true, "display_key": KEY_4, "context": "explorer", "exact": true},
	"explorer_view_yw_neg": {"id": "basis_yw_neg", "board_contexts": ["E4"], "keys": [KEY_5], "alt": true, "display_key": KEY_5, "context": "explorer", "exact": true},
	"explorer_view_yw_pos": {"id": "basis_yw_pos", "board_contexts": ["E4"], "keys": [KEY_6], "alt": true, "display_key": KEY_6, "context": "explorer", "exact": true},
	"explorer_slice_neg": {"id": "slice_neg", "board_contexts": ["E4"], "keys": [KEY_BRACKETLEFT], "display_key": KEY_BRACKETLEFT, "context": "explorer"},
	"explorer_slice_pos": {"id": "slice_pos", "board_contexts": ["E4"], "keys": [KEY_BRACKETRIGHT], "display_key": KEY_BRACKETRIGHT, "context": "explorer"},
	"shell_toggle_fullscreen": {"id": "fullscreen", "board_contexts": ["P2", "E2", "P3", "E3", "P4", "E4"], "keys": [KEY_F11], "alt_keys": [KEY_ENTER], "display_key": KEY_F11},
	"shell_help": {"id": "help", "board_contexts": ["P2", "E2", "P3", "E3", "P4", "E4"], "keys": [KEY_F1], "display_key": KEY_F1},
	"live_move_left": {"id": "move_x_neg", "board_contexts": ["P2"], "keys": [KEY_LEFT, KEY_A], "display_key": KEY_A},
	"live_move_right": {"id": "move_x_pos", "board_contexts": ["P2"], "keys": [KEY_RIGHT, KEY_D], "display_key": KEY_D},
	# One key, one meaning across dimensions (owner, Stage 56H): 2D rotates its
	# only plane with the 3D/4D XY keys (R counter-clockwise, T clockwise),
	# soft-drops with Shift (Ctrl kept, undisplayed) and restarts with Backspace.
	# 2D has no Z axis, so the owner kept W/Up clockwise and S/Down
	# counter-clockwise there as well (round 2). Z/X move along Y in the
	# Explorer and stay silent in 2D.
	"live_rotate_cw": {"id": "rotate_xy_pos", "board_contexts": ["P2"], "keys": [KEY_T, KEY_W, KEY_UP], "display_key": KEY_T},
	"live_rotate_ccw": {"id": "rotate_xy_neg", "board_contexts": ["P2"], "keys": [KEY_R, KEY_S, KEY_DOWN], "display_key": KEY_R},
	"live_soft_drop": {"id": "soft_drop", "board_contexts": ["P2"], "keys": [KEY_SHIFT, KEY_CTRL], "display_key": KEY_SHIFT},
	"live_hard_drop": {"id": "hard_drop", "board_contexts": ["P2", "P3", "P4"], "keys": [KEY_SPACE], "display_key": KEY_SPACE},
	"live_hold": {"id": "hold", "board_contexts": ["P2", "P3", "P4"], "keys": [KEY_C], "display_key": KEY_C},
	"live_pause": {"id": "pause", "board_contexts": ["P2", "P3", "P4"], "keys": [KEY_P], "display_key": KEY_P},
	"live_reset": {"id": "restart", "board_contexts": ["P2"], "keys": [KEY_BACKSPACE], "display_key": KEY_BACKSPACE},
	"live_2d_move_left": {"id": "move_x_neg", "board_contexts": ["P2"], "keys": [KEY_LEFT], "display_key": KEY_LEFT},
	"live_2d_move_right": {"id": "move_x_pos", "board_contexts": ["P2"], "keys": [KEY_RIGHT], "display_key": KEY_RIGHT},
	"live_2d_rotate_cw": {"id": "rotate_xy_pos", "board_contexts": ["P2"], "keys": [KEY_T], "display_key": KEY_T},
	"live_2d_rotate_ccw": {"id": "rotate_xy_neg", "board_contexts": ["P2"], "keys": [KEY_R], "display_key": KEY_R},
	"live_2d_soft_drop": {"id": "soft_drop", "board_contexts": ["P2"], "keys": [KEY_SHIFT], "display_key": KEY_SHIFT},
	"live_2d_hard_drop": {"id": "hard_drop", "board_contexts": ["P2"], "keys": [KEY_SPACE], "display_key": KEY_SPACE},
	"live_2d_pause": {"id": "pause", "board_contexts": ["P2"], "keys": [KEY_P], "display_key": KEY_P},
	"live_3d_move_x_neg": {"id": "move_x_neg", "board_contexts": ["P3"], "keys": [KEY_LEFT, KEY_A], "display_key": KEY_A},
	"live_3d_move_x_pos": {"id": "move_x_pos", "board_contexts": ["P3"], "keys": [KEY_RIGHT, KEY_D], "display_key": KEY_D},
	"live_3d_move_z_neg": {"id": "move_z_neg", "board_contexts": ["P3"], "keys": [KEY_UP, KEY_W], "display_key": KEY_W},
	"live_3d_move_z_pos": {"id": "move_z_pos", "board_contexts": ["P3"], "keys": [KEY_DOWN, KEY_S], "display_key": KEY_S},
	"live_3d_soft_drop": {"id": "soft_drop", "board_contexts": ["P3"], "keys": [KEY_SHIFT, KEY_CTRL], "display_key": KEY_SHIFT},
	"live_3d_hard_drop": {"id": "hard_drop", "board_contexts": ["P3"], "keys": [KEY_SPACE], "display_key": KEY_SPACE},
	"live_3d_rotate_xy_neg": {"id": "rotate_xy_neg", "board_contexts": ["P3"], "keys": [KEY_R], "display_key": KEY_R},
	"live_3d_rotate_xy_pos": {"id": "rotate_xy_pos", "board_contexts": ["P3"], "keys": [KEY_T], "display_key": KEY_T},
	"live_3d_rotate_xz_neg": {"id": "rotate_xz_neg", "board_contexts": ["P3"], "keys": [KEY_F], "display_key": KEY_F},
	"live_3d_rotate_xz_pos": {"id": "rotate_xz_pos", "board_contexts": ["P3"], "keys": [KEY_G], "display_key": KEY_G},
	"live_3d_rotate_yz_neg": {"id": "rotate_yz_neg", "board_contexts": ["P3"], "keys": [KEY_V], "display_key": KEY_V},
	"live_3d_rotate_yz_pos": {"id": "rotate_yz_pos", "board_contexts": ["P3"], "keys": [KEY_B], "display_key": KEY_B},
	"live_3d_pause": {"id": "pause", "board_contexts": ["P3"], "keys": [KEY_P], "display_key": KEY_P},
	"live_3d_reset": {"id": "restart", "board_contexts": ["P3"], "keys": [KEY_BACKSPACE], "display_key": KEY_BACKSPACE},
	"live_4d_move_x_neg": {"id": "move_x_neg", "board_contexts": ["P4"], "keys": [KEY_LEFT, KEY_A], "display_key": KEY_A},
	"live_4d_move_x_pos": {"id": "move_x_pos", "board_contexts": ["P4"], "keys": [KEY_RIGHT, KEY_D], "display_key": KEY_D},
	"live_4d_move_z_neg": {"id": "move_z_neg", "board_contexts": ["P4"], "keys": [KEY_UP, KEY_W], "display_key": KEY_W},
	"live_4d_move_z_pos": {"id": "move_z_pos", "board_contexts": ["P4"], "keys": [KEY_DOWN, KEY_S], "display_key": KEY_S},
	"live_4d_move_w_neg": {"id": "move_w_neg", "board_contexts": ["P4"], "keys": [KEY_Q], "display_key": KEY_Q},
	"live_4d_move_w_pos": {"id": "move_w_pos", "board_contexts": ["P4"], "keys": [KEY_E], "display_key": KEY_E},
	"live_4d_soft_drop": {"id": "soft_drop", "board_contexts": ["P4"], "keys": [KEY_SHIFT, KEY_CTRL], "display_key": KEY_SHIFT},
	"live_4d_hard_drop": {"id": "hard_drop", "board_contexts": ["P4"], "keys": [KEY_SPACE], "display_key": KEY_SPACE},
	"live_4d_rotate_xy_neg": {"id": "rotate_xy_neg", "board_contexts": ["P4"], "keys": [KEY_R], "display_key": KEY_R},
	"live_4d_rotate_xy_pos": {"id": "rotate_xy_pos", "board_contexts": ["P4"], "keys": [KEY_T], "display_key": KEY_T},
	"live_4d_rotate_xz_neg": {"id": "rotate_xz_neg", "board_contexts": ["P4"], "keys": [KEY_F], "display_key": KEY_F},
	"live_4d_rotate_xz_pos": {"id": "rotate_xz_pos", "board_contexts": ["P4"], "keys": [KEY_G], "display_key": KEY_G},
	"live_4d_rotate_yz_neg": {"id": "rotate_yz_neg", "board_contexts": ["P4"], "keys": [KEY_V], "display_key": KEY_V},
	"live_4d_rotate_yz_pos": {"id": "rotate_yz_pos", "board_contexts": ["P4"], "keys": [KEY_B], "display_key": KEY_B},
	"live_4d_rotate_xw_neg": {"id": "rotate_xw_neg", "board_contexts": ["P4"], "keys": [KEY_Y], "display_key": KEY_Y},
	"live_4d_rotate_xw_pos": {"id": "rotate_xw_pos", "board_contexts": ["P4"], "keys": [KEY_U], "display_key": KEY_U},
	"live_4d_rotate_yw_neg": {"id": "rotate_yw_neg", "board_contexts": ["P4"], "keys": [KEY_H], "display_key": KEY_H},
	"live_4d_rotate_yw_pos": {"id": "rotate_yw_pos", "board_contexts": ["P4"], "keys": [KEY_J], "display_key": KEY_J},
	"live_4d_rotate_zw_neg": {"id": "rotate_zw_neg", "board_contexts": ["P4"], "keys": [KEY_N], "display_key": KEY_N},
	"live_4d_rotate_zw_pos": {"id": "rotate_zw_pos", "board_contexts": ["P4"], "keys": [KEY_M], "display_key": KEY_M},
	"live_4d_pause": {"id": "pause", "board_contexts": ["P4"], "keys": [KEY_P], "display_key": KEY_P},
	"live_4d_reset": {"id": "restart", "board_contexts": ["P4"], "keys": [KEY_BACKSPACE], "display_key": KEY_BACKSPACE},
	"live_4d_camera_pitch_up": {"id": "look_pitch_up", "board_contexts": ["P2", "P3", "P4"], "keys": [KEY_I], "display_key": KEY_I},
	"live_4d_camera_pitch_down": {"id": "look_pitch_down", "board_contexts": ["P2", "P3", "P4"], "keys": [KEY_K], "display_key": KEY_K},
	"live_4d_camera_yaw_left": {"id": "look_yaw_left", "board_contexts": ["P2", "P3", "P4"], "keys": [KEY_O], "display_key": KEY_O},
	"live_4d_camera_yaw_right": {"id": "look_yaw_right", "board_contexts": ["P2", "P3", "P4"], "keys": [KEY_L], "display_key": KEY_L},
	# No main-row "+": it is Shift+=, and Shift is soft drop in Play.
	"live_4d_camera_zoom_in": {"id": "zoom_in", "board_contexts": ["P2", "P3", "P4"], "keys": [KEY_EQUAL, KEY_KP_ADD], "display_key": KEY_EQUAL},
	"live_4d_camera_zoom_out": {"id": "zoom_out", "board_contexts": ["P2", "P3", "P4"], "keys": [KEY_MINUS, KEY_KP_SUBTRACT], "display_key": KEY_MINUS},
	# Existing repository-wide view action IDs are reused for exact Stage 54C
	# basis turns. Piece rotations retain their separate live_4d_rotate_* IDs.
	"view_zx_neg": {"id": "basis_xz_neg", "board_contexts": ["P3", "P4"], "keys": [KEY_1], "display_key": KEY_1},
	"view_zx_pos": {"id": "basis_xz_pos", "board_contexts": ["P3", "P4"], "keys": [KEY_2], "display_key": KEY_2},
	"view_xw_neg": {"id": "basis_xw_neg", "board_contexts": ["P4"], "keys": [KEY_3], "display_key": KEY_3},
	"view_xw_pos": {"id": "basis_xw_pos", "board_contexts": ["P4"], "keys": [KEY_4], "display_key": KEY_4},
	"view_zw_neg": {"id": "basis_zw_neg", "board_contexts": ["P4"], "keys": [KEY_5], "display_key": KEY_5},
	"view_zw_pos": {"id": "basis_zw_pos", "board_contexts": ["P4"], "keys": [KEY_6], "display_key": KEY_6},
	"reset": {"id": "view_reset", "board_contexts": ["P2", "P3", "P4"], "keys": [KEY_0], "display_key": KEY_0},
	# Presentation only, in every live mode: nudge locked-cell opacity by the
	# registry step. Free of every piece, camera and Explorer binding.
	"live_locked_opacity_down": {"id": "opacity_down", "board_contexts": ["P2", "P3", "P4"], "keys": [KEY_7], "display_key": KEY_7},
	"live_fit_board": {"id": "view_fit", "board_contexts": ["P2", "P3", "P4"], "keys": [KEY_9], "display_key": KEY_9, "exact": true},
	"live_inspect": {"id": "inspect", "board_contexts": ["P2", "E2", "P3", "E3", "P4", "E4"], "keys": [KEY_QUOTELEFT], "display_key": KEY_QUOTELEFT},
	# The 2D camera turns without limits, so it alone has 90-degree steps and the
	# two faces. Pan follows wherever VIEW has room for its buttons.
	"live_2d_quarter_yaw_left": {"id": "quarter_yaw_left", "board_contexts": ["P2"], "keys": [KEY_O], "alt": true, "display_key": KEY_O, "exact": true},
	"live_2d_quarter_yaw_right": {"id": "quarter_yaw_right", "board_contexts": ["P2"], "keys": [KEY_L], "alt": true, "display_key": KEY_L, "exact": true},
	"live_2d_quarter_pitch_up": {"id": "quarter_pitch_up", "board_contexts": ["P2"], "keys": [KEY_I], "alt": true, "display_key": KEY_I, "exact": true},
	"live_2d_quarter_pitch_down": {"id": "quarter_pitch_down", "board_contexts": ["P2"], "keys": [KEY_K], "alt": true, "display_key": KEY_K, "exact": true},
	"live_2d_view_front": {"id": "view_front", "board_contexts": ["P2"], "keys": [KEY_0], "alt": true, "display_key": KEY_0, "exact": true},
	"live_2d_view_back": {"id": "view_back", "board_contexts": ["P2"], "keys": [KEY_9], "alt": true, "display_key": KEY_9, "exact": true},
	"live_2d_pan_left": {"id": "pan_left", "board_contexts": ["P2"], "keys": [KEY_LEFT], "alt": true, "display_key": KEY_LEFT, "exact": true},
	"live_2d_pan_right": {"id": "pan_right", "board_contexts": ["P2"], "keys": [KEY_RIGHT], "alt": true, "display_key": KEY_RIGHT, "exact": true},
	"live_2d_pan_up": {"id": "pan_up", "board_contexts": ["P2"], "keys": [KEY_UP], "alt": true, "display_key": KEY_UP, "exact": true},
	"live_2d_pan_down": {"id": "pan_down", "board_contexts": ["P2"], "keys": [KEY_DOWN], "alt": true, "display_key": KEY_DOWN, "exact": true},
	"live_locked_opacity_up": {"id": "opacity_up", "board_contexts": ["P2", "P3", "P4"], "keys": [KEY_8], "display_key": KEY_8},
}

# Board contexts: P = Play (including guided Play), E = Explore (including
# practice), by dimension. Every board binding names the contexts in which it
# dispatches; the effective table of a context is derived from that alone.
const BOARD_CONTEXTS := ["P2", "E2", "P3", "E3", "P4", "E4"]

# Canonical board operations. Legacy InputMap action names above are kept as
# compatibility adapters: each carries the canonical "id" it performs and the
# "board_contexts" in which it dispatches. Repeat policy: "repeat" re-fires
# while held after the shared initial delay, "hold" acts for as long as the key
# is down, "edge" fires once per press. Direction is the operation's sign.
const BOARD_OPERATIONS := {
	"move_x_neg": {"kind": "move", "label": "Move X−", "direction": -1, "repeat": "repeat"},
	"move_x_pos": {"kind": "move", "label": "Move X+", "direction": 1, "repeat": "repeat"},
	"move_y_neg": {"kind": "move", "label": "Move Y−", "direction": -1, "repeat": "repeat"},
	"move_y_pos": {"kind": "move", "label": "Move Y+", "direction": 1, "repeat": "repeat"},
	"move_z_neg": {"kind": "move", "label": "Move Z−", "direction": -1, "repeat": "repeat"},
	"move_z_pos": {"kind": "move", "label": "Move Z+", "direction": 1, "repeat": "repeat"},
	"move_w_neg": {"kind": "move", "label": "Move W−", "direction": -1, "repeat": "repeat"},
	"move_w_pos": {"kind": "move", "label": "Move W+", "direction": 1, "repeat": "repeat"},
	"rotate_xy_neg": {"kind": "rotate", "label": "Rotate XY −90°", "direction": -1, "repeat": "edge"},
	"rotate_xy_pos": {"kind": "rotate", "label": "Rotate XY +90°", "direction": 1, "repeat": "edge"},
	"rotate_xz_neg": {"kind": "rotate", "label": "Rotate XZ −90°", "direction": -1, "repeat": "edge"},
	"rotate_xz_pos": {"kind": "rotate", "label": "Rotate XZ +90°", "direction": 1, "repeat": "edge"},
	"rotate_yz_neg": {"kind": "rotate", "label": "Rotate YZ −90°", "direction": -1, "repeat": "edge"},
	"rotate_yz_pos": {"kind": "rotate", "label": "Rotate YZ +90°", "direction": 1, "repeat": "edge"},
	"rotate_xw_neg": {"kind": "rotate", "label": "Rotate XW −90°", "direction": -1, "repeat": "edge"},
	"rotate_xw_pos": {"kind": "rotate", "label": "Rotate XW +90°", "direction": 1, "repeat": "edge"},
	"rotate_yw_neg": {"kind": "rotate", "label": "Rotate YW −90°", "direction": -1, "repeat": "edge"},
	"rotate_yw_pos": {"kind": "rotate", "label": "Rotate YW +90°", "direction": 1, "repeat": "edge"},
	"rotate_zw_neg": {"kind": "rotate", "label": "Rotate ZW −90°", "direction": -1, "repeat": "edge"},
	"rotate_zw_pos": {"kind": "rotate", "label": "Rotate ZW +90°", "direction": 1, "repeat": "edge"},
	"soft_drop": {"kind": "drop", "label": "Soft drop", "direction": 0, "repeat": "hold"},
	"hard_drop": {"kind": "drop", "label": "Hard drop", "direction": 0, "repeat": "edge"},
	"hold": {"kind": "piece", "label": "Hold", "direction": 0, "repeat": "edge"},
	"start": {"kind": "session", "label": "Start", "direction": 0, "repeat": "edge"},
	"pause": {"kind": "session", "label": "Pause", "direction": 0, "repeat": "edge"},
	"restart": {"kind": "session", "label": "Restart", "direction": 0, "repeat": "edge"},
	"replace": {"kind": "session", "label": "Replace piece", "direction": 0, "repeat": "edge"},
	"retry": {"kind": "session", "label": "Retry object", "direction": 0, "repeat": "edge"},
	"view_fit": {"kind": "view", "label": "Fit", "direction": 0, "repeat": "edge"},
	"view_reset": {"kind": "view", "label": "Reset view", "direction": 0, "repeat": "edge"},
	"zoom_in": {"kind": "view", "label": "Zoom in", "direction": 1, "repeat": "repeat"},
	"zoom_out": {"kind": "view", "label": "Zoom out", "direction": -1, "repeat": "repeat"},
	"look_pitch_up": {"kind": "view", "label": "Pitch up", "direction": 1, "repeat": "repeat"},
	"look_pitch_down": {"kind": "view", "label": "Pitch down", "direction": -1, "repeat": "repeat"},
	"look_yaw_left": {"kind": "view", "label": "Yaw left", "direction": -1, "repeat": "repeat"},
	"look_yaw_right": {"kind": "view", "label": "Yaw right", "direction": 1, "repeat": "repeat"},
	"quarter_yaw_left": {"kind": "view", "label": "Yaw left 90°", "direction": -1, "repeat": "edge"},
	"quarter_yaw_right": {"kind": "view", "label": "Yaw right 90°", "direction": 1, "repeat": "edge"},
	"quarter_pitch_up": {"kind": "view", "label": "Pitch up 90°", "direction": 1, "repeat": "edge"},
	"quarter_pitch_down": {"kind": "view", "label": "Pitch down 90°", "direction": -1, "repeat": "edge"},
	"view_front": {"kind": "view", "label": "Front view", "direction": 0, "repeat": "edge"},
	"view_back": {"kind": "view", "label": "Back view", "direction": 0, "repeat": "edge"},
	"view_plan": {"kind": "view", "label": "Plan view", "direction": 0, "repeat": "edge"},
	"view_bottom": {"kind": "view", "label": "Bottom view", "direction": 0, "repeat": "edge"},
	"pan_left": {"kind": "view", "label": "Pan left", "direction": -1, "repeat": "repeat"},
	"pan_right": {"kind": "view", "label": "Pan right", "direction": 1, "repeat": "repeat"},
	"pan_up": {"kind": "view", "label": "Pan up", "direction": 1, "repeat": "repeat"},
	"pan_down": {"kind": "view", "label": "Pan down", "direction": -1, "repeat": "repeat"},
	"basis_xy_neg": {"kind": "basis", "label": "XY basis −", "direction": -1, "repeat": "edge"},
	"basis_xy_pos": {"kind": "basis", "label": "XY basis +", "direction": 1, "repeat": "edge"},
	"basis_xz_neg": {"kind": "basis", "label": "XZ basis −", "direction": -1, "repeat": "edge"},
	"basis_xz_pos": {"kind": "basis", "label": "XZ basis +", "direction": 1, "repeat": "edge"},
	"basis_yz_neg": {"kind": "basis", "label": "YZ basis −", "direction": -1, "repeat": "edge"},
	"basis_yz_pos": {"kind": "basis", "label": "YZ basis +", "direction": 1, "repeat": "edge"},
	"basis_xw_neg": {"kind": "basis", "label": "XW basis −", "direction": -1, "repeat": "edge"},
	"basis_xw_pos": {"kind": "basis", "label": "XW basis +", "direction": 1, "repeat": "edge"},
	"basis_yw_neg": {"kind": "basis", "label": "YW basis −", "direction": -1, "repeat": "edge"},
	"basis_yw_pos": {"kind": "basis", "label": "YW basis +", "direction": 1, "repeat": "edge"},
	"basis_zw_neg": {"kind": "basis", "label": "ZW basis −", "direction": -1, "repeat": "edge"},
	"basis_zw_pos": {"kind": "basis", "label": "ZW basis +", "direction": 1, "repeat": "edge"},
	"slice_neg": {"kind": "view", "label": "Previous slice", "direction": -1, "repeat": "edge"},
	"slice_pos": {"kind": "view", "label": "Next slice", "direction": 1, "repeat": "edge"},
	"inspect": {"kind": "view", "label": "Inspect", "direction": 0, "repeat": "hold"},
	"opacity_down": {"kind": "presentation", "label": "Locked cells more see-through", "direction": -1, "repeat": "edge"},
	"opacity_up": {"kind": "presentation", "label": "Locked cells less see-through", "direction": 1, "repeat": "edge"},
	"help": {"kind": "shell", "label": "Help", "direction": 0, "repeat": "edge"},
	"toggle_hints": {"kind": "shell", "label": "Toggle key hints", "direction": 0, "repeat": "edge"},
	"next_dimension": {"kind": "shell", "label": "Next dimension", "direction": 0, "repeat": "edge"},
	"main_menu": {"kind": "shell", "label": "Main menu", "direction": 0, "repeat": "edge"},
	"fullscreen": {"kind": "shell", "label": "Fullscreen", "direction": 0, "repeat": "edge"},
	"replay_quit": {"kind": "shell", "label": "Quit replay", "direction": 0, "repeat": "edge"},
}

# Shell actions registered by the app beside the board actions. They are also
# used by the replay viewer and menus, so their InputMap names are stable.
# "builtin" actions belong to Godot's InputMap and are never registered here.
# Both Enter and Space reach ui_accept, which starts a waiting Play session
# before the hard-drop route sees Space.
const SHELL_ACTION_SPECS := {
	# H toggles hints in the replay viewer only. On a 2D or 3D board it is
	# reserved: YW rotation in 4D owns it, and F1 opens Help.
	"replay_toggle_help": {"id": "toggle_hints", "board_contexts": [], "keys": [KEY_H], "display_key": KEY_H},
	"replay_quit": {"id": "replay_quit", "board_contexts": [], "keys": [KEY_Q, KEY_ESCAPE], "display_key": KEY_Q},
	"quit": {"id": "main_menu", "board_contexts": ["P2", "E2", "P3", "E3", "P4", "E4"], "keys": [KEY_ESCAPE], "display_key": KEY_ESCAPE},
	"mode_toggle_replay_live": {"id": "next_dimension", "board_contexts": ["P2", "E2", "P3", "E3", "P4", "E4"], "keys": [KEY_TAB], "display_key": KEY_TAB},
	"ui_accept": {"id": "start", "board_contexts": ["P2", "P3", "P4"], "keys": [KEY_ENTER, KEY_SPACE], "display_key": KEY_ENTER, "builtin": true, "when": "waiting"},
}

# One semantic inventory owns every piece rotation pair. Consumers use this
# metadata for input routing and public labels.
const ROTATION_CONTROL_SPECS := [
	{"owner": "piece", "plane": "XY", "negative_action": "live_4d_rotate_xy_neg", "positive_action": "live_4d_rotate_xy_pos"},
	{"owner": "piece", "plane": "XZ", "negative_action": "live_4d_rotate_xz_neg", "positive_action": "live_4d_rotate_xz_pos"},
	{"owner": "piece", "plane": "YZ", "negative_action": "live_4d_rotate_yz_neg", "positive_action": "live_4d_rotate_yz_pos"},
	{"owner": "piece", "plane": "XW", "negative_action": "live_4d_rotate_xw_neg", "positive_action": "live_4d_rotate_xw_pos"},
	{"owner": "piece", "plane": "YW", "negative_action": "live_4d_rotate_yw_neg", "positive_action": "live_4d_rotate_yw_pos"},
	{"owner": "piece", "plane": "ZW", "negative_action": "live_4d_rotate_zw_neg", "positive_action": "live_4d_rotate_zw_pos"},
]

# Presentation order and command grouping only. K1 selects each context's
# InputMap adapters, availability and keys. Inspection is a held gesture.
const VIEW_ACTIONS := [
	{"operation": "XY", "role": "view_exact", "commands": ["basis_xy_neg", "basis_xy_pos"]},
	{"operation": "XZ", "role": "view_exact", "commands": ["basis_xz_neg", "basis_xz_pos"], "re_slices": false},
	{"operation": "YZ", "role": "view_exact", "commands": ["basis_yz_neg", "basis_yz_pos"]},
	{"operation": "XW", "role": "view_exact", "commands": ["basis_xw_neg", "basis_xw_pos"], "re_slices": true},
	{"operation": "YW", "role": "view_exact", "commands": ["basis_yw_neg", "basis_yw_pos"]},
	{"operation": "ZW", "role": "view_exact", "commands": ["basis_zw_neg", "basis_zw_pos"], "re_slices": true},
	{"operation": "Yaw", "role": "view_orient", "commands": ["look_yaw_left", "look_yaw_right"]},
	{"operation": "Pitch", "role": "view_orient", "commands": ["look_pitch_up", "look_pitch_down"]},
	{"operation": "Yaw 90°", "role": "view_orient", "commands": ["quarter_yaw_left", "quarter_yaw_right"]},
	{"operation": "Pitch 90°", "role": "view_orient", "commands": ["quarter_pitch_up", "quarter_pitch_down"]},
	{"operation": "Front", "role": "view_orient", "commands": ["view_front"]},
	{"operation": "Back", "role": "view_orient", "commands": ["view_back"]},
	{"operation": "Plan", "role": "view_orient", "commands": ["view_plan"]},
	{"operation": "Bottom", "role": "view_orient", "commands": ["view_bottom"]},
	{"operation": "Zoom", "role": "view_framing", "commands": ["zoom_out", "zoom_in"]},
	{"operation": "Pan ↔", "role": "view_framing", "commands": ["pan_left", "pan_right"]},
	{"operation": "Pan ↕", "role": "view_framing", "commands": ["pan_up", "pan_down"]},
	{"operation": "Fit", "role": "view_framing", "commands": ["view_fit"]},
	{"operation": "Reset", "role": "view_framing", "commands": ["view_reset"]},
	{"operation": "Slice", "role": "view_slice", "commands": ["slice_neg", "slice_pos"]},
]
const VIEW_CONTEXTS := ["live", "explore"]

# The unlimited-tilt trial in Play 3D and 4D (unified controls K6b). Off unless
# the Game is launched with this argument; nothing saves it. While on, Play also
# answers the existing 90-degree pitch, Plan and Bottom keys.
const PLAY_TILT_TRIAL_ARGUMENT := "--play-tilt-trial"
const PLAY_TILT_TRIAL_CONTEXTS := ["P3", "P4"]
const PLAY_TILT_TRIAL_ACTIONS := ["live_2d_quarter_pitch_up", "live_2d_quarter_pitch_down", "explorer_view_plan", "explorer_view_bottom"]
static var play_tilt_trial := false
const VIEW_ROLE_ORDER := ["view_exact", "view_orient", "view_framing", "view_slice"]


# Only static IDs are cached. Display keys still follow InputMap rebinding.
static var _view_rows_by_board := {}


static func view_actions(context: String, dimension: int) -> Array:
	assert(context in VIEW_CONTEXTS)
	var board := board_context("live_%dd" % dimension, context == "explore")
	var cached := [board, play_tilt_trial]
	if _view_rows_by_board.has(cached):
		return _view_rows_by_board[cached].duplicate(true)
	var adapters := {}
	for action in board_actions(board):
		adapters[action_operation(action)] = action
	var result: Array = []
	for row in VIEW_ACTIONS:
		var actions: Array = []
		for command in row.commands:
			if adapters.has(command):
				actions.append(adapters[command])
		if actions.size() == row.commands.size():
			var resolved: Dictionary = row.duplicate(true)
			resolved["actions"] = actions
			if _tilt_trial_covers(board) and actions[0] in PLAY_TILT_TRIAL_ACTIONS:
				resolved["keys_only"] = true # The locked cockpit keeps its buttons.
			result.append(resolved)
	_view_rows_by_board[cached] = result
	return result.duplicate(true)


# One dispatch record per bound action: what a key dispatcher matches and the
# command it runs.
static func view_input_actions(context: String, dimension: int) -> Array:
	var result: Array = []
	for row in view_actions(context, dimension):
		for index in row.actions.size():
			var action := str(row.actions[index])
			result.append({"action": action, "command": str(row.commands[index]), "kind": "view", "role": str(row.role), "exact": exact_binding(action), "held": repeat_policy(action) == "repeat"})
	return result


# Modifier-exact bindings: a plain key whose Alt chord is a different action,
# or a key that must not fire while a modifier is held.
static func exact_binding(action_name: String) -> bool:
	return bool(ACTION_SPECS.get(action_name, {}).get("exact", false))


static func _view_row(operation: String, dimension: int) -> Dictionary:
	for row in view_actions("live", dimension):
		if row.operation == operation:
			return row
	assert(false, "unknown VIEW operation %s" % operation)
	return {}


# A VIEW row as a Help/VIEW item: [binding text, label, metadata]. The metadata
# names the row's commands and actions, so a VIEW button, a Help row and the
# key dispatchers name the same operation. Label and binding text are the
# caller's presentation; they default to the operation and the bound keys.
static func _view_item(row: Dictionary, label: String = "", binding: String = "", separator: String = "/") -> Array:
	var operation: String = row.operation
	var actions: Array = row.actions
	var commands: Array = row.commands
	var metadata := {"operation": operation}
	if actions.size() == 2:
		metadata.merge({
			"negative_action": actions[0], "positive_action": actions[1],
			"negative_command": commands[0], "positive_command": commands[1],
			"negative_binding": _display_key(actions[0]), "positive_binding": _display_key(actions[1]),
		})
		if binding.is_empty():
			binding = _pair(actions[0], actions[1], separator)
	else:
		metadata.merge({"command": commands[0], "action": actions[0]})
		if binding.is_empty():
			binding = _display_key(actions[0])
	return [binding, operation if label.is_empty() else label, metadata]


# Shared by Explorer's interactive VIEW helper and its keyboard dispatcher.
static func practice_view_control_groups(mode: String) -> Array:
	return explorer_profile(int(mode.trim_prefix("live_").trim_suffix("d"))).view_groups


static func _explorer_view_groups(dimension: int) -> Array:
	var groups: Array = []
	var rows := view_actions("explore", dimension)
	for role in VIEW_ROLE_ORDER:
		var items: Array = []
		for row in rows:
			if row.role == role:
				items.append(_view_item(row))
		if not items.is_empty():
			groups.append({"cockpit_role": role, "items": items})
	groups.append({"cockpit_role": "view_pointer", "items": pointer_items("explore", dimension)})
	return groups


# The mouse gestures that move the view: orbit, pan and zoom in every mode.
static func pointer_items(context: String, dimension: int) -> Array:
	return live_4d_pointer_helper_items() if context == "live" and dimension == 4 else camera_helper_items()


# Board context of a live mode: "P3" for Play 3D, "E4" for Explore 4D.
static func board_context(mode: String, explore: bool) -> String:
	return ("E" if explore else "P") + mode.trim_prefix("live_").trim_suffix("d")


static func _board_spec(action_name: String) -> Dictionary:
	if ACTION_SPECS.has(action_name):
		return ACTION_SPECS[action_name]
	return SHELL_ACTION_SPECS.get(action_name, {})


# Canonical operation performed by a legacy action name, or "" if unknown.
static func action_operation(action_name: String) -> String:
	return str(_board_spec(action_name).get("id", ""))


static func is_board_action_available(action_name: String, context: String) -> bool:
	return context in _board_spec(action_name).get("board_contexts", []) or (_tilt_trial_covers(context) and action_name in PLAY_TILT_TRIAL_ACTIONS)


static func _tilt_trial_covers(context: String) -> bool:
	return play_tilt_trial and context in PLAY_TILT_TRIAL_CONTEXTS


# Legacy action names that dispatch in a board context, in registry order.
static func board_actions(context: String) -> Array:
	var result: Array = []
	for table in [ACTION_SPECS, SHELL_ACTION_SPECS]:
		for action_name in table:
			if context in table[action_name].get("board_contexts", []):
				result.append(str(action_name))
	if _tilt_trial_covers(context):
		result.append_array(PLAY_TILT_TRIAL_ACTIONS)
	return result


static func repeat_policy(action_name: String) -> String:
	return str(BOARD_OPERATIONS.get(action_operation(action_name), {}).get("repeat", "edge"))


# Declared default events, independent of runtime rebinding, so the effective
# table of a context is deterministic.
static func default_binding_events(action_name: String) -> Array:
	var spec := _board_spec(action_name)
	var events: Array = []
	for keycode in spec.get("keys", []):
		var event := InputEventKey.new()
		event.keycode = int(keycode)
		event.shift_pressed = bool(spec.get("shift", false))
		event.alt_pressed = bool(spec.get("alt", false))
		events.append(event)
	for keycode in spec.get("alt_keys", []):
		var event := InputEventKey.new()
		event.keycode = int(keycode)
		event.alt_pressed = true
		events.append(event)
	return events


# One row per declared chord: chord label, legacy action, canonical operation,
# repeat policy and any state qualifier ("when"). Sorted by chord, then action.
static func effective_bindings(context: String) -> Array:
	var rows: Array = []
	for action_name in board_actions(context):
		var spec := _board_spec(action_name)
		for event in default_binding_events(action_name):
			rows.append({"chord": _binding_label(event), "action": action_name, "id": action_operation(action_name), "repeat": repeat_policy(action_name), "when": str(spec.get("when", ""))})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [a.chord, a.action] < [b.chord, b.action])
	return rows


# Chords that two different operations claim unconditionally in one context.
# Legacy aliases of one operation share a chord without conflict, and a
# state-qualified binding (ui_accept while waiting) is resolved before them.
static func chord_conflicts(context: String) -> Array:
	var owners := {}
	for row in effective_bindings(context):
		if not str(row.when).is_empty():
			continue
		var ids: Array = owners.get(row.chord, [])
		if not row.id in ids:
			ids.append(row.id)
		owners[row.chord] = ids
	var conflicts: Array = []
	for chord in owners:
		if owners[chord].size() > 1:
			conflicts.append([chord, owners[chord]])
	return conflicts


# A key chord as compact buttons show it on a platform: macOS shows modifier
# symbols, other platforms spell them out.
static func chord_glyph(event: InputEventKey, platform: String) -> String:
	return chord_modifiers(event, platform) + _key_label(event.keycode if event.keycode != KEY_NONE else event.physical_keycode)


static func chord_modifiers(event: InputEventKey, platform: String) -> String:
	var mac := platform == "macOS"
	var parts: Array[String] = []
	if event.ctrl_pressed: parts.append("⌃" if mac else "Ctrl+")
	if event.alt_pressed: parts.append("⌥" if mac else "Alt+")
	if event.shift_pressed: parts.append("⇧" if mac else "Shift+")
	if event.meta_pressed: parts.append("⌘" if mac else "Meta+")
	return "".join(parts)


# The platform whose modifier labels compact keys use; tests pin it so their
# fixtures read the same on every machine.
static var glyph_platform := OS.get_name()


# An action's display key for a compact button, with arrow keys as arrows. Help
# and tooltips keep the spelled-out display_key().
static func compact_key(action_name: String) -> String:
	var event := _display_event(action_name)
	if not event is InputEventKey:
		return display_key(action_name)
	var arrows := {KEY_LEFT: "←", KEY_RIGHT: "→", KEY_UP: "↑", KEY_DOWN: "↓"}
	if arrows.has(event.keycode):
		return chord_modifiers(event, glyph_platform) + str(arrows[event.keycode])
	return chord_glyph(event, glyph_platform)


# The modifiers of that key alone, as compact_key() writes them.
static func key_modifiers(action_name: String) -> String:
	var event := _display_event(action_name)
	return chord_modifiers(event, glyph_platform) if event is InputEventKey else ""


static func action_specs() -> Dictionary:
	return ACTION_SPECS.duplicate(true)


static func camera_control_specs() -> Dictionary:
	return CAMERA_CONTROL_SPECS.duplicate(true)


static func rotation_control_specs(owner: String = "") -> Array:
	var result: Array = []
	for raw_spec in ROTATION_CONTROL_SPECS:
		var spec: Dictionary = raw_spec
		if owner.is_empty() or str(spec.get("owner", "")) == owner:
			result.append(spec.duplicate(true))
	return result


# Play's exact 4D view turns, in the shape the HUD's basis buttons consume.
static func exact_camera_rotation_specs() -> Array:
	var result: Array = []
	for row in view_actions("live", 4):
		if row.role == "view_exact":
			result.append({"owner": "camera", "plane": row.operation, "negative_action": row.actions[0], "positive_action": row.actions[1], "re_slices": row.re_slices})
	return result


static func camera_control_for_button(button: MouseButton) -> String:
	for control_id in CAMERA_CONTROL_SPECS:
		var spec: Dictionary = CAMERA_CONTROL_SPECS[control_id]
		if int(spec.get("button", -1)) == button or button in spec.get("buttons", []):
			return control_id
	return ""


static func is_camera_button(button: MouseButton) -> bool:
	return not camera_control_for_button(button).is_empty()


static func camera_helper_items() -> Array:
	var items: Array = []
	for control_id in ["camera_orbit", "camera_pan", "camera_zoom"]:
		var spec: Dictionary = CAMERA_CONTROL_SPECS[control_id]
		items.append([str(spec["display"]), str(spec["helper"]), {"operation": {"camera_orbit": "Orient", "camera_pan": "Translate", "camera_zoom": "Zoom"}[control_id]}])
	return items


# The same gestures in short form, for a panel footer.
static func live_4d_pointer_helper_items() -> Array:
	return [
		[str(CAMERA_CONTROL_SPECS["camera_orbit"]["display"]), "Orient slices", {"operation": "Orient"}],
		[str(CAMERA_CONTROL_SPECS["camera_pan"]["display"]), "Translate framing", {"operation": "Translate"}],
		[str(CAMERA_CONTROL_SPECS["camera_zoom"]["display"]), "Zoom", {"operation": "Zoom"}],
	]


static func pair_display(first_action: String, second_action: String) -> String:
	return _pair(first_action, second_action, " / ")


# Help-only (no cockpit role), so the locked View strip is unchanged.
static func _display_help_group() -> Dictionary:
	return {"group": "Display", "items": [
		[_pair("live_locked_opacity_down", "live_locked_opacity_up", " / "), "Locked cells more / less see-through"],
		["Cells button", "Cycle locked-cell opacity presets"],
	]}


static func display_key(action_name: String) -> String:
	return _display_key(action_name)


static func control_hint_groups(mode: String, basis_snapshot: Dictionary = {}, control_frame: Dictionary = {}) -> Array:
	match mode:
		"live_2d":
			return _live_2d_groups(control_frame)
		"live_3d":
			return _live_3d_groups(control_frame)
		"live_4d":
			return _live_4d_groups(basis_snapshot, control_frame)
		_:
			return []


# Full Help owns expanded descriptions. Keep the compact legend independent.
static func full_help_groups(mode: String, basis: Dictionary, frame: Dictionary) -> Array:
	var explore := mode.begins_with("explore_")
	var dimension := int(mode.get_slice("_", 1).trim_suffix("d"))
	var groups := explorer_help_groups(dimension, frame) if explore else control_hint_groups(mode, basis, frame)
	for group in groups:
		var rows: Array = group.items
		match group.group:
			"Session":
				rows[0][1] = "Pause / resume — press once to pause, again to continue."
				rows[1][1] = "Restart Game (Delete on Mac)"
				rows.insert(1, _inspect_item("Play continues."))
			"Practice":
				rows.append(_inspect_item("The object stays where it is."))
			"Piece movement":
				if dimension >= 3 or explore:
					for index in (1 if dimension == 2 else 2):
						var prefix := ("explorer" if explore else mode) + "_move_" + ("x" if index == 0 else "z")
						rows[index][0] = _all_keys(prefix + "_neg") + " / " + _all_keys(prefix + "_pos")
			"Drop":
				if not explore:
					rows[0][0] = _all_keys("live_soft_drop" if mode == "live_2d" else mode + "_soft_drop")
			"Pointer":
				if mode in ["live_3d", "live_4d"]:
					rows.append(["Axis click", "Bottom-left arrows or labels — horizontal for Side, vertical for Top, depth for Front. Drag to orbit."])
					rows.append(["View Actions", "Choose Iso, Front, Side, Back, Top or Opposite Iso."])
			"Display":
				rows.append(["Settings", "Camera & 4D — save, replace, recall or clear the preferred view for this dimension. Reset View keeps it."])
			"Navigation":
				rows.append([_all_keys("shell_toggle_fullscreen", " / "), "Toggle fullscreen. On Mac, Alt means Option and Enter means Return."])
				if explore:
					rows.append(["Tab", "Explore %dD" % (2 if dimension == 4 else dimension + 1)])
				rows.append([_display_key("shell_help"), "Open this Help. On a Mac laptop, hold Fn if F1 changes the brightness. Settings > Accessibility hides the key hints."])
				rows.append(["Main menu", "2 / 3 / 4 play · E explore · C setup · S settings · H help · A about · D advanced · Esc quit"])
	if not explore:
		for index in groups.size():
			if groups[index].group == "Session":
				groups.push_front(groups.pop_at(index))
				break
	return groups


# The permanent cockpit strip selects gameplay and session groups through
# metadata on the existing authoritative help groups. It therefore consumes
# the same action identities, applicability, plane labels, and display bindings
# rather than maintaining a second inventory.
static func piece_control_groups(mode: String, basis_snapshot: Dictionary = {}, control_frame: Dictionary = {}) -> Array:
	var result: Array = []
	var groups := control_hint_groups(mode, basis_snapshot, control_frame)
	for expected_role in ["translate", "drop", "rotate", "hold", "session"]:
		for source_group in groups:
			if str(source_group.get("cockpit_role", "")) == expected_role:
				var group: Dictionary = source_group.duplicate(true)
				# A row may show fewer keys in the locked cockpit legend than Help
				# lists (owner, 56H round 2: 2D rotation shows Up/W and Down/S).
				for item in group.get("items", []):
					var metadata: Dictionary = item[2] if item.size() > 2 and item[2] is Dictionary else {}
					if metadata.has("legend_binding"):
						item[0] = str(metadata["legend_binding"])
				result.append(group)
	return result


# Rail, wide and compact deck layouts share one semantic inventory.
static func play_legend_groups(mode: String, basis_snapshot: Dictionary = {}, control_frame: Dictionary = {}) -> Array:
	return piece_control_groups(mode, basis_snapshot, control_frame)


# XY is the flat board's only plane, so its turns keep their board direction
# from behind, whichever frame the view-relative controls use.
static func rotation_follows_view(dimension: int) -> bool:
	return dimension > 2


# Help and the guide explain the 2D frames with the same sentences.
const FLAT_TURN_NOTE := "XY turns stay fixed to the board and look reversed from behind."


const EXPLORE_FRAME_NOTE := "Choose beside MOVE: View keys follow the screen, Board keys keep to the board's own axes."


static func flat_frame_note(relative: bool) -> String:
	return "A/D follow the view horizontally. " + FLAT_TURN_NOTE if relative else "A/D follow board X. XY turns stay fixed to the board."


# Presentation/input inventory only; native providers retain geometry/topology truth.
# Each call returns detached data.
static func explorer_profile(dimension: int, basis_snapshot: Dictionary = {}, control_frame: Dictionary = {}) -> Dictionary:
	assert(dimension in [2, 3, 4])
	var mode := "live_%dd" % dimension
	var axes: Array = []
	for label in "xyzw".substr(0, dimension):
		var prefix := "explorer_move_%s_" % label
		var axis := {"label": label, "negative_command": "move_%s_neg" % label, "positive_command": "move_%s_pos" % label, "negative_action": prefix + "neg", "positive_action": prefix + "pos", "relative": true, "repeat": repeat_policy(prefix + "neg") == "repeat"}
		axes.append(axis)
	var planes: Array = []
	for spec in rotation_control_specs("piece"):
		var label: String = str(spec.plane).to_lower()
		if (dimension < 4 and "w" in label) or (dimension < 3 and "z" in label): continue
		planes.append({"label": label, "negative_command": "rotate_%s_neg" % label, "positive_command": "rotate_%s_pos" % label, "negative_action": "explorer_rotate_" + label + "_neg", "positive_action": "explorer_rotate_" + label + "_pos", "alias_actions": ["explorer_2d_rotate_xy_neg", "explorer_2d_rotate_xy_pos"] if dimension == 2 else [], "relative": rotation_follows_view(dimension)})
	var session := {
		"replace": {"label": "Replace piece", "command": "replace", "action": "explorer_replace_piece"},
		"target": {"label": "New target", "command": "target", "action": ""},
		"retry": {"label": "Retry object", "command": "retry", "action": "explorer_retry"},
		"play": {"label": "Play", "command": "play", "action": ""},
	}
	var actions: Array = []
	for record in axes + planes:
		actions.append([record.negative_action, record.negative_command])
		actions.append([record.positive_action, record.positive_command])
	actions.append([session.retry.action, session.retry.command])
	var topologies: Array = []
	for record in [["Bounded", "bounded"], ["Cylinder · wrap X", "cylinder_x"], ["Cylinder · wrap Y", "cylinder_y"], ["Torus", "torus"], ["Möbius strip", "mobius"], ["Klein bottle", "klein"], ["Projective · experimental", "projective"], ["Sphere", "sphere_adjacent_positive"]]:
		topologies.append({"label": record[0], "id": record[1], "disabled": dimension != 2 and record[1] != "bounded"})
	var view_groups := _explorer_view_groups(dimension)
	var context := board_context(mode, true)
	return {"input_actions": _explorer_input_actions(dimension, axes, planes, session), "axes": axes, "rotation_planes": planes, "session": session, "piece_actions": actions, "topologies": topologies, "view_groups": view_groups, "piece_groups": _explorer_piece_groups(mode, axes, planes, session, basis_snapshot, control_frame), "capabilities": {"camera_orbit": is_board_action_available("explorer_camera_yaw_left", context), "basis_turns": is_board_action_available("explorer_view_xy_neg", context), "slice": is_board_action_available("explorer_slice_neg", context), "relative_frame": true, "topology_selector": dimension == 2}}


# Help's Explore card: the practice piece keys, then every VIEW helper group,
# so Help names the same keys (all six 4D view planes) as the Explorer panel.
static func explorer_help_groups(dimension: int, frame: Dictionary = {}) -> Array:
	# View is what Help describes unless Board is in force.
	var board := str(frame.get("translation_frame", "relative")) == "absolute"
	var profile := explorer_profile(dimension, {}, frame if board else {})
	var groups: Array = profile.piece_groups.duplicate(true)
	groups[0]["note"] += " " + EXPLORE_FRAME_NOTE
	var titles := {"view_exact": "View rotation · all six planes" if dimension == 4 else "View rotation · exact 90° turns", "view_orient": "Look", "view_framing": "Framing", "view_slice": "Slice", "view_pointer": "Pointer"}
	for raw_group in profile.view_groups:
		var group: Dictionary = raw_group.duplicate(true)
		group["group"] = str(titles.get(str(group.get("cockpit_role", "")), "View"))
		groups.append(group)
	groups.append({"group": "Navigation", "items": [["Esc", "Main Menu"]]})
	return groups


static func _explorer_piece_groups(mode: String, axes: Array, planes: Array, session: Dictionary, basis_snapshot: Dictionary, control_frame: Dictionary) -> Array:
	# One structure for every dimension: planar moves (compass), the vertical
	# Up/Down pair, rotation planes and the practice session keys. Translation
	# descriptions consume the same configured control frame in every dimension.
	var groups: Array = []
	var flat := mode == "live_2d"
	var legacy := control_frame.is_empty()
	var relative := str(control_frame.get("translation_frame", "relative")) == "relative"
	var rotation_relative := str(control_frame.get("rotation_frame", "relative")) == "relative"
	var visible_axes: Array = basis_snapshot.get("visible_axes", ["X", "+Y", "Z"])
	var axis_values := {"x": str(control_frame.get("horizontal_axis", visible_axes[0] if mode == "live_4d" else "+X")), "z": str(control_frame.get("depth_axis", visible_axes[2] if mode == "live_4d" else "+Z")), "w": str(control_frame.get("slice_axis", basis_snapshot.get("slice_axis", "+W")))}
	var move_rows: Array = []
	var planar: Array = ["x"] if flat else (["x", "z", "w"] if mode == "live_4d" else ["x", "z"])
	for label in planar:
		var axis: Dictionary = axes.filter(func(record): return record.label == label)[0]
		var direction: String = {"x": "horizontal", "z": "depth", "w": "slice"}[label]
		var signed_axis: String = axis_values[label] if relative and not legacy else "+" + label.to_upper()
		var text: String = ("Visible X - / +" if label == "x" else ("Visible Z - / +" if label == "z" else "Slice W - / +")) if legacy and mode == "live_4d" else (({"x": "Left / Right", "z": "Forward / Back", "w": "Slice - / +"}[label] + " [%s]" % signed_axis) if relative and not legacy else label.to_upper() + "− / " + label.to_upper() + "+")
		move_rows.append([_pair(axis.negative_action, axis.positive_action, " / " if mode == "live_4d" else "/"), text, {"cockpit_direction": direction, "signed_axis": signed_axis}])
	var y: Dictionary = axes.filter(func(record): return record.label == "y")[0]
	# An exact view turn can put another axis upright; Z/X then move along it.
	var vertical_axis := str(control_frame.get("vertical_axis", "+Y")) if relative else "+Y"
	move_rows.append([_pair(y.negative_action, y.positive_action), "Y− / Y+" if vertical_axis == "+Y" else "Up / Down [%s]" % vertical_axis, {"cockpit_direction": "vertical", "signed_axis": vertical_axis}])
	var rotation_rows: Array = []
	if flat:
		# One row per direction, like Play 2D, so the one-handed keys fit.
		rotation_rows = [
			[_all_keys(planes[0].negative_action) + "/" + _all_keys(planes[0].alias_actions[0]), "Rotate counter-clockwise", {"plane": "XY"}],
			[_all_keys(planes[0].positive_action) + "/" + _all_keys(planes[0].alias_actions[1]), "Rotate clockwise", {"plane": "XY"}],
		]
	for plane in ([] if flat else planes):
		var text: String = ("" if mode == "live_4d" else "Rotate ") + str(plane.label).to_upper()
		var row: Array = [_pair(plane.negative_action, plane.positive_action, " / " if mode == "live_4d" else "/"), text]
		if mode == "live_4d": row.append({"operation": str(plane.label).to_upper()})
		rotation_rows.append(row)
	var movement_note := flat_frame_note(relative) if flat else (("Controls follow the current view; Forward recedes and Back approaches until the board is upside down, where they swap." if mode == "live_3d" else "Controls follow the current view.") if relative else "Keys keep to the board's own axes, however it is turned.")
	var rotation_note := (("Planes follow the current view." if rotation_relative else "Canonical XYZ planes.") if mode == "live_3d" else ("Left: CCW · Right: CW" if legacy else ("Left: CCW · Right: CW · Planes follow the current view." if rotation_relative else "Left: CCW · Right: CW · Canonical XY/XZ/YZ/XW/YW/ZW planes.")))
	groups.append({"group": "Piece movement", "cockpit_role": "translate", "note": movement_note, "items": move_rows})
	groups.append({"group": "Piece rotation", "cockpit_role": "rotate", "items": rotation_rows})
	if not flat:
		groups[0]["note"] += " A crossed circle means away from you, a dotted one toward you."
		groups[-1]["note"] = rotation_note
	groups.append({"group": "Practice", "cockpit_role": "session", "items": [[_display_key(session.replace.action), session.replace.label], [_display_key(session.retry.action), session.retry.label]]})
	return groups


static func _explorer_input_actions(dimension: int, axes: Array, planes: Array, session: Dictionary) -> Array:
	var actions: Array = [{"action": session.replace.action, "command": session.replace.command, "kind": "session", "exact": exact_binding(session.replace.action)}]
	actions.append_array(view_input_actions("explore", dimension))
	for collection in [axes, planes]:
		for record in collection:
			for prefix in ["negative_", "positive_"]:
				actions.append({"action": record[prefix + "action"], "command": record[prefix + "command"], "kind": "move" if collection == axes else "rotate", "relative": record.relative, "repeat": record.get("repeat", false)})
			# A 2D alias pair (S/W for R/T) dispatches the same command.
			var aliases: Array = record.get("alias_actions", [])
			for index in aliases.size():
				var prefix := "negative_" if index == 0 else "positive_"
				actions.append({"action": aliases[index], "command": record[prefix + "command"], "kind": "rotate", "relative": record.relative})
	for action_name in ["explorer_reject_hold", "explorer_reject_hard_drop"]:
		actions.append({"action": action_name, "command": action_operation(action_name), "kind": "rejected"})
	actions.append({"action": session.retry.action, "command": session.retry.command, "kind": "session"})
	return actions


# Passive cockpit consumers select role metadata, never prose labels or a
# second action/binding inventory. Only Live 4D currently exposes this deck.
static func view_control_groups(mode: String, basis_snapshot: Dictionary = {}, control_frame: Dictionary = {}) -> Array:
	var result: Array = []
	for source_group in control_hint_groups(mode, basis_snapshot, control_frame):
		var role := str(source_group.get("cockpit_role", ""))
		if role.begins_with("view_"):
			result.append(source_group.duplicate(true))
	return result


# The live cockpit is a progressive-disclosure view of the same public action
# contract, not a second binding table. Visible action buttons own Fit, Reset,
# Restart, navigation, and exact 4D re-slicing, so passive cockpit help omits
# those conceptual duplicates while the full How to Play surface stays intact.
static func cockpit_hint_groups(mode: String, basis_snapshot: Dictionary = {}, control_frame: Dictionary = {}) -> Array:
	var groups := control_hint_groups(mode, basis_snapshot, control_frame)
	var result: Array = []
	for source_group in groups:
		var group: Dictionary = source_group.duplicate(true)
		var group_name := str(group.get("group", ""))
		if group_name == "Navigation" or (mode == "live_4d" and group_name == "Exact camera rotation"):
			continue
		var items: Array = []
		for item in group.get("items", []):
			var action_label := str(item[1]) if item.size() > 1 else ""
			if action_label.begins_with("Fit View") or action_label.begins_with("Reset View") or action_label == "Restart Game":
				continue
			items.append(item)
		if items.is_empty():
			continue
		group["items"] = items
		if group_name == "Camera":
			group["group"] = "View gestures"
		result.append(group)
	return result


static func _live_2d_groups(control_frame: Dictionary = {}) -> Array:
	var legacy := control_frame.is_empty()
	var relative := str(control_frame.get("translation_frame", "relative")) == "relative"
	var horizontal := str(control_frame.get("horizontal_axis", "+X"))
	var movement_label := "Move left / right" if legacy else ("Left / Right [%s]" % horizontal if relative else "X− / X+")
	var movement_meta := {"cockpit_direction": "horizontal", "signed_axis": horizontal if relative else "+X"}
	return [
		{"group": "Piece movement", "cockpit_role": "translate", "note": flat_frame_note(relative), "items": [[_pair("live_move_left", "live_move_right"), movement_label, movement_meta], [_pair("live_2d_move_left", "live_2d_move_right"), movement_label, movement_meta]]},
		{"group": "Piece rotation", "cockpit_role": "rotate", "items": [[_all_keys("live_rotate_cw"), "Rotate clockwise", {"legend_binding": _keys_among("live_rotate_cw", [KEY_UP, KEY_W])}], [_all_keys("live_rotate_ccw"), "Rotate counter-clockwise", {"legend_binding": _keys_among("live_rotate_ccw", [KEY_DOWN, KEY_S])}]]},
		{"group": "Drop", "cockpit_role": "drop", "items": [[_display_key("live_soft_drop"), "Soft Drop", {"operation": "Soft"}], [_display_key("live_hard_drop"), "Hard Drop", {"operation": "Hard"}]]},
		{"group": "Piece management", "cockpit_role": "hold", "items": [[_display_key("live_hold"), "Hold"]]},
		# 2D double-click is a full Reset View (owner, round 2): the flat board
		# has nothing a framing-only Fit would keep, so one gesture restores it.
		# Fit stays on the Fit View button.
		{"group": "Framing", "cockpit_role": "view_framing", "items": [_live_fit_item(2, "Fit button"), _view_item(_view_row("Reset", 2), "Reset View (restore flat canonical view)", "Double-click / %s" % _display_key(_view_row("Reset", 2).actions[0])), _live_zoom_item(2), _look_item(_view_row("Pan ↔", 2)), _look_item(_view_row("Pan ↕", 2))]},
		{"group": "Look", "cockpit_role": "view_orient", "items": view_actions("live", 2).filter(func(row): return row.role == "view_orient").map(_look_item)},
		# Help lists the 2D mouse camera; the View strip names it in a tooltip.
		{"group": "Pointer", "items": camera_helper_items()},
		{"group": "Session", "cockpit_role": "session", "items": [[_display_key("live_pause"), "Pause"], [_display_key("live_reset"), "Restart Game"]]},
		_display_help_group(),
		{"group": "Navigation", "items": [["Tab", "Play 3D"], ["Esc", "Main Menu"]]},
	]


static func _live_3d_groups(control_frame: Dictionary = {}) -> Array:
	var legacy := control_frame.is_empty()
	var relative := str(control_frame.get("translation_frame", "relative")) == "relative"
	var rotation_relative := str(control_frame.get("rotation_frame", "relative")) == "relative"
	var horizontal := str(control_frame.get("horizontal_axis", "+X"))
	var depth := str(control_frame.get("depth_axis", "+Z"))
	var move_rows := [
		[_pair("live_3d_move_x_neg", "live_3d_move_x_pos"), "X− / X+", {"cockpit_direction": "horizontal", "signed_axis": "+X"}],
		[_pair("live_3d_move_z_neg", "live_3d_move_z_pos"), "Z− / Z+", {"cockpit_direction": "depth", "signed_axis": "+Z"}],
	] if legacy or not relative else [
		[_pair("live_3d_move_x_neg", "live_3d_move_x_pos"), "Left / Right [%s]" % horizontal, {"cockpit_direction": "horizontal", "signed_axis": horizontal}],
		[_pair("live_3d_move_z_neg", "live_3d_move_z_pos"), "Forward / Back [%s]" % depth, {"cockpit_direction": "depth", "signed_axis": depth}],
	]
	var rotation_note := "Planes follow the current view." if rotation_relative else "Canonical XYZ planes."
	return [
		{"group": "Piece movement", "cockpit_role": "translate", "note": "Controls follow the current view; Forward recedes and Back approaches." if relative else "Canonical X/Z axes.", "items": move_rows},
		{"group": "Piece rotation", "cockpit_role": "rotate", "note": rotation_note, "items": [[_pair("live_3d_rotate_xy_neg", "live_3d_rotate_xy_pos"), "Rotate XY"], [_pair("live_3d_rotate_xz_neg", "live_3d_rotate_xz_pos"), "Rotate XZ"], [_pair("live_3d_rotate_yz_neg", "live_3d_rotate_yz_pos"), "Rotate YZ"]]},
		{"group": "Drop", "cockpit_role": "drop", "items": [[_display_key("live_3d_soft_drop"), "Soft Drop", {"operation": "Soft"}], [_display_key("live_3d_hard_drop"), "Hard Drop", {"operation": "Hard"}]]},
		{"group": "Piece management", "cockpit_role": "hold", "items": [[_display_key("live_hold"), "Hold"]]},
		{"group": "Look", "cockpit_role": "view_orient", "items": [_view_item(_view_row("Pitch", 3), "Pitch up / down", "", " / "), _view_item(_view_row("Yaw", 3), "Yaw left / right", "", " / ")]},
		{"group": "View turns", "cockpit_role": "view_exact", "items": [_view_item(_view_row("XZ", 3), "Turn the board 90° (XZ)", "", " / ")]},
		{"group": "Framing", "cockpit_role": "view_framing", "items": [_live_zoom_item(3), _live_fit_item(3, "Double-click"), _view_item(_view_row("Reset", 3), "Reset View (restore canonical view)")]},
		{"group": "Pointer", "cockpit_role": "view_pointer", "items": camera_helper_items()},
		{"group": "Session", "cockpit_role": "session", "items": [[_display_key("live_3d_pause"), "Pause"], [_display_key("live_3d_reset"), "Restart Game"]]},
		_display_help_group(),
		{"group": "Navigation", "items": [["Tab", "Play 4D"], ["Esc", "Main Menu"]]},
	] + _tilt_trial_groups(3)


static func _live_4d_groups(basis_snapshot: Dictionary = {}, control_frame: Dictionary = {}) -> Array:
	var legacy := control_frame.is_empty()
	var relative := str(control_frame.get("translation_frame", "relative")) == "relative"
	var rotation_relative := str(control_frame.get("rotation_frame", "relative")) == "relative"
	var visible_axes: Array = basis_snapshot.get("visible_axes", ["X", "+Y", "Z"])
	var horizontal_axis := str(control_frame.get("horizontal_axis", visible_axes[0] if visible_axes.size() > 0 else "+X"))
	var depth_axis := str(control_frame.get("depth_axis", visible_axes[2] if visible_axes.size() > 2 else "+Z"))
	var slice_axis := str(control_frame.get("slice_axis", basis_snapshot.get("slice_axis", "+W")))
	var move_rows := [
		[_pair("live_4d_move_x_neg", "live_4d_move_x_pos", " / "), "Visible X - / +", {"cockpit_direction": "horizontal", "signed_axis": "+X"}],
		[_pair("live_4d_move_z_neg", "live_4d_move_z_pos", " / "), "Visible Z - / +", {"cockpit_direction": "depth", "signed_axis": "+Z"}],
		[_pair("live_4d_move_w_neg", "live_4d_move_w_pos", " / "), "Slice W - / +", {"cockpit_direction": "slice", "signed_axis": "+W"}],
	] if legacy else ([
		[_pair("live_4d_move_x_neg", "live_4d_move_x_pos", " / "), "Left / Right [%s]" % horizontal_axis, {"cockpit_direction": "horizontal", "signed_axis": horizontal_axis}],
		[_pair("live_4d_move_z_neg", "live_4d_move_z_pos", " / "), "Forward / Back [%s]" % depth_axis, {"cockpit_direction": "depth", "signed_axis": depth_axis}],
		[_pair("live_4d_move_w_neg", "live_4d_move_w_pos", " / "), "Slice - / + [%s]" % slice_axis, {"cockpit_direction": "slice", "signed_axis": slice_axis}],
	] if relative else [
		[_pair("live_4d_move_x_neg", "live_4d_move_x_pos", " / "), "X− / X+", {"cockpit_direction": "horizontal", "signed_axis": "+X"}],
		[_pair("live_4d_move_z_neg", "live_4d_move_z_pos", " / "), "Z− / Z+", {"cockpit_direction": "depth", "signed_axis": "+Z"}],
		[_pair("live_4d_move_w_neg", "live_4d_move_w_pos", " / "), "W− / W+", {"cockpit_direction": "slice", "signed_axis": "+W"}],
	])
	return [
		{"group": "Piece movement", "cockpit_role": "translate", "note": "Controls follow the current view." if relative else "Canonical X/Z/W axes.", "items": move_rows},
		{"group": "Drop", "cockpit_role": "drop", "items": [[_display_key("live_4d_soft_drop"), "Soft Drop", {"operation": "Soft"}], [_display_key("live_4d_hard_drop"), "Hard Drop", {"operation": "Hard"}]]},
		{"group": "Piece rotation", "cockpit_role": "rotate", "note": "Left: CCW · Right: CW" if legacy else ("Left: CCW · Right: CW · Planes follow the current view." if rotation_relative else "Left: CCW · Right: CW · Canonical XY/XZ/YZ/XW/YW/ZW planes."), "items": _rotation_hint_items("piece")},
		{"group": "Exact camera rotation", "cockpit_role": "view_exact", "note": "Exact presentation basis; Y stays down", "items": _exact_camera_rotation_hint_items()},
		# Help-only (no cockpit role): the three Y-plane view turns tilt gravity,
		# so Play keeps them in the Explorer (owner, 56H round 2).
		{"group": "Explore-only view turns", "items": [_explore_only_turns_item()]},
		{"group": "Slice orientation", "cockpit_role": "view_orient", "items": [_view_item(_view_row("Pitch", 4), "Pitch up / down", "", " / "), _view_item(_view_row("Yaw", 4), "Yaw left / right", "", " / ")]},
		{"group": "Framing", "cockpit_role": "view_framing", "items": [_live_zoom_item(4), _live_fit_item(4, "Double-click"), _view_item(_view_row("Reset", 4), "Reset View (basis, slice orientation, framing)")]},
		{"group": "Pointer", "cockpit_role": "view_pointer", "items": live_4d_pointer_helper_items()},
		{"group": "Piece management", "cockpit_role": "hold", "items": [[_display_key("live_hold"), "Hold"]]},
		{"group": "Session", "cockpit_role": "session", "items": [[_display_key("live_4d_pause"), "Pause"], [_display_key("live_4d_reset"), "Restart Game"]]},
		_display_help_group(),
		{"group": "Navigation", "items": [["Tab", "Play 2D"], ["Esc", "Main Menu"]]},
	] + _tilt_trial_groups(4)


# Help-only (no cockpit role): the locked cockpit has no buttons for these.
static func _tilt_trial_groups(dimension: int) -> Array:
	if not play_tilt_trial:
		return []
	var labels := {"Pitch 90°": "Pitch up / down by exactly 90°", "Plan": "Plan view, straight down", "Bottom": "Bottom view, straight up"}
	var rows := view_actions("live", dimension).filter(func(row): return labels.has(row.operation))
	return [{"group": "Tilt trial", "note": "Pitch has no limit. Reset View returns to the opening view.", "items": rows.map(func(row): return _view_item(row, labels[row.operation], "", " / "))}]


# The Y-plane view turns exist only in Explore 4D: the VIEW rows bound there
# and not in Play. Help shows their key range.
static func _explore_only_turns_item() -> Array:
	var play := view_actions("live", 4).map(func(row): return row.operation)
	var rows := view_actions("explore", 4).filter(func(row): return row.role == "view_exact" and row.operation not in play)
	var planes: Array = rows.map(func(row): return str(row.operation))
	return ["%s … %s" % [_display_key(rows[0].actions[0]), _display_key(rows[-1].actions[1])], "%s and %s view turns, in Explore 4D where nothing falls" % [", ".join(planes.slice(0, -1)), planes[-1]]]


static func _inspect_item(promise: String) -> Array:
	var key := _display_key("live_inspect")
	var hint := "Hold and drag to inspect. Release to restore the view. " + promise
	if key == "Backtick":
		key = "`  Backtick"
		hint += " On Mac, use the grave accent (`) without Shift. Look below Esc or beside left Shift, depending on layout."
	return [key, hint]


# A view row under the words Help and VIEW use for it.
static func _look_item(row: Dictionary) -> Array:
	var labels := {
		"Yaw": "Yaw left / right", "Pitch": "Pitch up / down",
		"Yaw 90°": "Yaw left / right by exactly 90°", "Pitch 90°": "Pitch up / down by exactly 90°",
		"Front": "Front view, face-on. Keeps pan and zoom", "Back": "Back view, face-on from behind",
		"Pan ↔": "Pan left / right", "Pan ↕": "Pan up / down",
	}
	return _view_item(row, labels.get(row.operation, ""), "", " / ")


# Play's Fit row names the pointer gesture before its key.
static func _live_fit_item(dimension: int, gesture: String) -> Array:
	return _view_item(_view_row("Fit", dimension), "Fit View (framing only)", "%s / %s" % [gesture, _display_key(_view_row("Fit", dimension).actions[0])])


# Play's Zoom row lists every bound key, not only the display key.
static func _live_zoom_item(dimension: int) -> Array:
	var actions: Array = _view_row("Zoom", dimension).actions
	return _view_item(_view_row("Zoom", dimension), "Zoom out / in", "%s / %s" % [_all_keys(actions[0], " / "), _all_keys(actions[1], " / ")])


static func _rotation_hint_items(owner: String) -> Array:
	var items: Array = []
	for spec in rotation_control_specs(owner):
		items.append([
			_pair(str(spec["negative_action"]), str(spec["positive_action"]), " / "),
			str(spec["plane"]),
			{"operation": str(spec["plane"])},
		])
	return items


# One pass over one descriptor collection: labels and key pairs cannot drift
# apart by index because both are read from the same spec.
static func _exact_camera_rotation_hint_items() -> Array:
	var items: Array = []
	for spec in exact_camera_rotation_specs():
		var suffix := " (re-slice)" if bool(spec.get("re_slices", false)) else ""
		items.append(_view_item(_view_row(str(spec["plane"]), 4), "%s - / +%s" % [str(spec["plane"]), suffix], "", " / "))
	return items


static func _pair(first_action: String, second_action: String, separator: String = "/") -> String:
	return "%s%s%s" % [_display_key(first_action), separator, _display_key(second_action)]


static func _display_key(action_name: String) -> String:
	var event := _display_event(action_name)
	return _binding_label(event) if event != null else "Unbound"


static func _display_event(action_name: String) -> InputEvent:
	var spec: Dictionary = ACTION_SPECS.get(action_name, {})
	var events := binding_events(action_name)
	for event in events:
		if event is InputEventKey and event.keycode == int(spec.get("display_key", KEY_NONE)) and not event.get_modifiers_mask():
			return event
	return events[0] if not events.is_empty() else null


# An action's key labels, the display key first, for taught text.
static func key_labels(action_name: String) -> Array:
	var labels: Array = [_display_key(action_name)]
	for event in binding_events(action_name):
		var label := _binding_label(event)
		if not labels.has(label):
			labels.append(label)
	return labels


# The action's current bindings among `keycodes`, in binding order.
static func _keys_among(action_name: String, keycodes: Array, separator: String = "/") -> String:
	var labels: Array[String] = []
	for event in binding_events(action_name):
		if event is InputEventKey and (event as InputEventKey).keycode in keycodes and not event.get_modifiers_mask():
			var label := _binding_label(event)
			if not labels.has(label):
				labels.append(label)
	return separator.join(labels) if not labels.is_empty() else _display_key(action_name)


static func _all_keys(action_name: String, separator: String = "/") -> String:
	var labels: Array[String] = []
	for event in binding_events(action_name):
		var label := _binding_label(event)
		if not labels.has(label):
			labels.append(label)
	return separator.join(labels) if not labels.is_empty() else "Unbound"


# Defaults seed absent actions. Once registered, even an empty event list is
# authoritative: clearing/rebinding must never resurrect a printed default.
static func binding_events(action_name: String) -> Array:
	if InputMap.has_action(action_name):
		return InputMap.action_get_events(action_name)
	var events: Array = []
	for keycode in ACTION_SPECS.get(action_name, {}).get("keys", []):
		var event := InputEventKey.new()
		event.keycode = int(keycode)
		event.shift_pressed = bool(ACTION_SPECS.get(action_name, {}).get("shift", false))
		event.alt_pressed = bool(ACTION_SPECS.get(action_name, {}).get("alt", false))
		events.append(event)
	for keycode in ACTION_SPECS.get(action_name, {}).get("alt_keys", []):
		var event := InputEventKey.new()
		event.keycode = int(keycode)
		event.alt_pressed = true
		events.append(event)
	return events


static func binding_signature() -> String:
	var bindings: Array = []
	for action_name in ACTION_SPECS:
		bindings.append([action_name, binding_events(action_name).map(func(event): return _binding_label(event))])
	return JSON.stringify(bindings)


static func _binding_label(event: InputEvent) -> String:
	if not event is InputEventKey:
		return event.as_text()
	var key := event as InputEventKey
	var label := _key_label(key.keycode if key.keycode != KEY_NONE else key.physical_keycode)
	var modifiers: Array[String] = []
	if key.ctrl_pressed: modifiers.append("Ctrl")
	if key.alt_pressed: modifiers.append("Alt")
	if key.shift_pressed: modifiers.append("Shift")
	if key.meta_pressed: modifiers.append("Meta")
	modifiers.append(label)
	return "+".join(modifiers)


static func _key_label(keycode: int) -> String:
	match keycode:
		KEY_QUOTELEFT:
			return "Backtick"
		KEY_LEFT:
			return "Left"
		KEY_RIGHT:
			return "Right"
		KEY_UP:
			return "Up"
		KEY_DOWN:
			return "Down"
		KEY_SPACE:
			return "Space"
		KEY_CTRL:
			return "Ctrl"
		KEY_SHIFT:
			return "Shift"
		KEY_BACKSPACE:
			return "Backspace"
		KEY_COMMA:
			return ","
		KEY_PERIOD:
			return "."
		KEY_EQUAL:
			return "="
		KEY_PLUS, KEY_KP_ADD:
			return "+"
		KEY_MINUS, KEY_KP_SUBTRACT:
			return "-"
		KEY_SEMICOLON:
			return ";"
		KEY_APOSTROPHE:
			return "'"
		KEY_BRACKETLEFT:
			return "["
		KEY_BRACKETRIGHT:
			return "]"
		_:
			return OS.get_keycode_string(keycode)
