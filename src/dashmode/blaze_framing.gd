class_name BlazeFraming
extends RefCounted

## Smallest the cube may ever be on screen, in dp (a thumb-sized readable cube).
const MIN_PLAYER_DP: float = 14.0
## Cube visual size in canvas units (blaze_rush.gd PLAYER_SIZE).
const PLAYER_SIZE: float = 28.0
const MAX_ZOOM: float = 2.0
## The 16:9 camera height. A view this short or shorter keeps it exactly.
const BASE_CAM_Y: float = 360.0
## Camera x lead over the cube (cube sits this far left of screen centre).
const BASE_LOOK_AHEAD: float = 240.0
const GROUND_Y: float = BlazeRushLayouts.GROUND_Y
## Where the ground line sits on a TALL view (share of the visible height).
const GROUND_SCREEN_FRAC: float = 0.66
## The telegraph shows a hazard TELEGRAPH_LEAD (450) ahead; keep that on screen
## with a little margin.
const TELEGRAPH_SIGHT: float = 490.0
## The floor band's authored depth (lit top 60 + body 160) and the extra bleed
## drawn below the view so a rounding error can never show a strip under it.
const BAND_DEPTH: float = 220.0
const BAND_BLEED: float = 64.0
## Window taller than wide by this ratio counts as portrait (same rule as
## TouchMetrics.orientation_of).
const PORTRAIT_RATIO: float = 1.1

## Pad added to the backdrop fill so the drawn tile is always slightly larger
## than the viewport (see blaze_rush.gd TILE_SAFE_PAD_PX for the two-times-wrong
## history of this constant).
const PLATE_PAD_PX: float = 2.0
## A plate magnified more than this to cover the view is a blur, not a backdrop.
const PORTRAIT_FILL_LIMIT: float = 2.2
## The horizon band is the plate's rows from this fraction down (the glow + the
## treeline), drawn width-fit. Above it a 2-stop gradient takes over.
const HORIZON_REGION_TOP: float = 0.40
## The band's bottom tucks this far below the floor top (behind the floor band).
const HORIZON_TUCK: float = 120.0
## Height of the soft fade that hides the seam between gradient and band.
const HORIZON_FADE_H: float = 56.0

const SKY_STOPS: Dictionary = {
	1: [Color(0.200, 0.148, 0.349), Color(0.677, 0.220, 0.606)],
	2: [Color(0.007, 0.148, 0.341), Color(0.031, 0.422, 0.649)],
	3: [Color(0.639, 0.219, 0.133), Color(0.949, 0.543, 0.223)],
}

## Camera + band numbers for a viewport of `view` canvas units under `m`.
## Returns {zoom, cam_y, look_ahead, band_depth, vis, ground_screen_y,
## ground_frac, portrait}. `vis` is the world area on screen (view / zoom).
static func compute(view: Vector2, m: TouchMetrics) -> Dictionary:
	var dp: float = 1.0
	if m != null and m.dp > 0.0:
		dp = m.dp
	var zoom: float = clampf(MIN_PLAYER_DP * dp / PLAYER_SIZE, 1.0, MAX_ZOOM)
	var vis: Vector2 = view / zoom
	var cam_y: float = minf(BASE_CAM_Y, GROUND_Y - (GROUND_SCREEN_FRAC - 0.5) * vis.y)
	var look_ahead: float = maxf(BASE_LOOK_AHEAD, TELEGRAPH_SIGHT - vis.x * 0.5)
	var need: float = (cam_y + vis.y * 0.5) - GROUND_Y
	var band_depth: float = BAND_DEPTH
	if need > BAND_DEPTH + 0.01:
		band_depth = need + BAND_BLEED
	var ground_screen_y: float = view.y * 0.5 + zoom * (GROUND_Y - cam_y)
	return {
		"zoom": zoom,
		"cam_y": cam_y,
		"look_ahead": look_ahead,
		"band_depth": band_depth,
		"vis": vis,
		"ground_screen_y": ground_screen_y,
		"ground_frac": ground_screen_y / maxf(view.y, 1.0),
		"portrait": is_portrait(view),
	}

static func is_portrait(view: Vector2) -> bool:
	return view.y > view.x * PORTRAIT_RATIO

static func backdrop_plan(view: Vector2, tex_size: Vector2, ground_screen_y: float) -> Dictionary:
	var tw: float = maxf(tex_size.x, 1.0)
	var th: float = maxf(tex_size.y, 1.0)
	var cover: float = maxf((view.y + PLATE_PAD_PX) / th, (view.x + PLATE_PAD_PX) / tw)
	if cover <= PORTRAIT_FILL_LIMIT:
		var drawn_w: float = ceilf(tw * cover)
		return {
			"mode": &"cover",
			"fill": drawn_w / tw,
			"drawn_width": drawn_w,
			"region": Rect2(0.0, 0.0, tw, th),
			"pos_y": 0.0,
			"sky_height": 0.0,
			"fade_y": 0.0,
		}
	var fill: float = (view.x + PLATE_PAD_PX) / tw
	var drawn_width: float = ceilf(tw * fill)
	fill = drawn_width / tw
	var top_row: float = floorf(th * HORIZON_REGION_TOP)
	var region := Rect2(0.0, top_row, tw, th - top_row)
	var band_h: float = region.size.y * fill
	var band_bottom: float = ground_screen_y + HORIZON_TUCK
	var band_top: float = maxf(band_bottom - band_h, 0.0)
	return {
		"mode": &"horizon",
		"fill": fill,
		"drawn_width": drawn_width,
		"region": region,
		"pos_y": band_top,
		"sky_height": band_top,
		"fade_y": band_top,
	}

## The two gradient colours (top, horizon) for a realm.
static func sky_stops(level_index: int) -> Array[Color]:
	var raw: Array = SKY_STOPS.get(level_index, SKY_STOPS[1])
	var out: Array[Color] = []
	for c: Color in raw:
		out.append(c)
	return out
