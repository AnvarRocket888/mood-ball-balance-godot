class_name Icons

## Codepoints из CupertinoIcons (cupertino_icons 1.0.8).

const ARCHIVEBOX := 0xf4e1
const ARROW_DOWN_DOC := 0xf4ed
const BOLT_FILL := 0xf598
const BRIEFCASE_FILL := 0xf5a2
const CALENDAR := 0xf5b0
const CAMERA := 0xf3f5
const CAMERA_FILL := 0xf3f6
const CHART_BAR_ALT_FILL := 0xf8b7
const CHECKMARK_CIRCLE_FILL := 0xf3ff
const CHECKMARK_SEAL_FILL := 0xf5cc
const CHEVRON_FORWARD := 0xf3d1
const CIRCLE := 0xf401
const CIRCLE_FILL := 0xf400
const CIRCLE_GRID_3X3_FILL := 0xf5ed
const CLOCK := 0xf4be
const CLOUD_FILL := 0xf5fb
const COMPASS_FILL := 0xf8cb
const DOC_ON_CLIPBOARD := 0xf632
const FLAG_FILL := 0xf66f
const FLAME_FILL := 0xf673
const GAUGE := 0xf686
const GEAR_ALT_FILL := 0xf43d
const HEART_FILL := 0xf443
const HEXAGON_FILL := 0xf6c4
const HOURGLASS := 0xf6c7
const HOUSE_FILL := 0xf6ca
const LOCK_FILL := 0xf4c9
const LOCK_OPEN_FILL := 0xf6fb
const MIC_FILL := 0xf461
const MONEY_DOLLAR := 0xf8e9
const MONEY_DOLLAR_CIRCLE_FILL := 0xf8eb
const MOON_STARS_FILL := 0xf71b
const MOON_ZZZ_FILL := 0xf71d
const NUMBER_CIRCLE_FILL := 0xf72a
const PENCIL := 0xf37e
const PERSON_2_FILL := 0xf741
const PLAY_FILL := 0xf488
const REPEAT := 0xf7bf
const SPARKLES := 0xf7e8
const SQUARE_LIST_FILL := 0xf915
const STAR_CIRCLE_FILL := 0xf821
const STAROFLIFE_FILL := 0xf827
const STOP_FILL := 0xf82b
const SUNRISE_FILL := 0xf83f
const TAG_FILL := 0xf48d
const TODAY := 0xf91b
const TRASH := 0xf4c4
const WAVEFORM_PATH := 0xf897

const BY_NAME := {
	"archivebox": ARCHIVEBOX,
	"arrow_down_doc": ARROW_DOWN_DOC,
	"bolt_fill": BOLT_FILL,
	"briefcase_fill": BRIEFCASE_FILL,
	"calendar": CALENDAR,
	"camera": CAMERA,
	"camera_fill": CAMERA_FILL,
	"chart_bar_alt_fill": CHART_BAR_ALT_FILL,
	"checkmark_circle_fill": CHECKMARK_CIRCLE_FILL,
	"checkmark_seal_fill": CHECKMARK_SEAL_FILL,
	"chevron_forward": CHEVRON_FORWARD,
	"circle": CIRCLE,
	"circle_fill": CIRCLE_FILL,
	"circle_grid_3x3_fill": CIRCLE_GRID_3X3_FILL,
	"clock": CLOCK,
	"cloud_fill": CLOUD_FILL,
	"compass_fill": COMPASS_FILL,
	"doc_on_clipboard": DOC_ON_CLIPBOARD,
	"flag_fill": FLAG_FILL,
	"flame_fill": FLAME_FILL,
	"gauge": GAUGE,
	"gear_alt_fill": GEAR_ALT_FILL,
	"heart_fill": HEART_FILL,
	"hexagon_fill": HEXAGON_FILL,
	"hourglass": HOURGLASS,
	"house_fill": HOUSE_FILL,
	"lock_fill": LOCK_FILL,
	"lock_open_fill": LOCK_OPEN_FILL,
	"mic_fill": MIC_FILL,
	"money_dollar": MONEY_DOLLAR,
	"money_dollar_circle_fill": MONEY_DOLLAR_CIRCLE_FILL,
	"moon_stars_fill": MOON_STARS_FILL,
	"moon_zzz_fill": MOON_ZZZ_FILL,
	"number_circle_fill": NUMBER_CIRCLE_FILL,
	"pencil": PENCIL,
	"person_2_fill": PERSON_2_FILL,
	"play_fill": PLAY_FILL,
	"repeat": REPEAT,
	"sparkles": SPARKLES,
	"square_list_fill": SQUARE_LIST_FILL,
	"star_circle_fill": STAR_CIRCLE_FILL,
	"staroflife_fill": STAROFLIFE_FILL,
	"stop_fill": STOP_FILL,
	"sunrise_fill": SUNRISE_FILL,
	"tag_fill": TAG_FILL,
	"today": TODAY,
	"trash": TRASH,
	"waveform_path": WAVEFORM_PATH,
}


static func text(code: int) -> String:
	return String.chr(code)


static func code(name: String) -> int:
	return BY_NAME.get(name, 0)
