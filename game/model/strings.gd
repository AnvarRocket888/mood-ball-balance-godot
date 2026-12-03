class_name AppStrings

## Фиксированные тексты UI. Динамические строки — статические функции,
## как во Flutter.

const TAB_NOW := "Now"
const TAB_WAVE := "Wave"
const TAB_RETROSPECTIVE := "Retrospective"
const TAB_COSMOS := "Cosmos"

const NOW_TITLE := "Now"
const NOW_SUBTITLE := "Pull the ball toward how you feel, then let go."
const NO_CHECK_INS_TODAY := "No check-ins yet today"

const WAVE_TITLE := "Wave"
const INSIGHTS_HEADING := "Insights"
const WAVE_EMPTY_TITLE := "No mood logged yet today"
const WAVE_EMPTY_MESSAGE := "Head to the Now tab and pull the ball to log your first check-in."

const RETROSPECTIVE_TITLE := "Retrospective"
const WEEK_WAVE_HEADING := "Your week in a wave"
const NOTABLE_MOMENTS_HEADING := "Notable moments"
const LANDSCAPE_HEADING := "Emotional landscape of the week"
const LANDSCAPE_HILLS_LEGEND := "Hills — positive stretches"
const LANDSCAPE_VALLEYS_LEGEND := "Valleys — negative stretches"
const NOTE_PLACEHOLDER := "What happened around this moment?"
const SAVE_NOTE := "Save note"
const NOTE_SAVED := "Saved"
const LOCKED_TITLE := "Not enough data yet"

const STARDUST_DROP_SKIP := "Skip"
const STARDUST_DROP_CONTINUE := "Continue"
const STARDUST_TAGS_PROMPT := "What's contributing to this? (optional)"

const COSMOS_TITLE := "Cosmos"
const STREAK_CARD_TITLE := "Streak"
const LONGEST_STREAK_LABEL := "Longest"
const TOTAL_CHECK_INS_LABEL := "Total check-ins"
const SKY_MAP_HEADING := "Sky Map"
const SKY_MAP_CAPTION := "Every star is a day you checked in."
const ACHIEVEMENTS_HEADING := "Achievements"
const SHOP_HEADING := "Shop"
const SHOP_STARDUST_BALANCE := "Stardust"
const SHOP_EQUIPPED := "Equipped"
const SHOP_OWNED := "Owned"

const HISTORY_TITLE := "History"
const HISTORY_EMPTY_TITLE := "Nothing logged yet"
const HISTORY_EMPTY_MESSAGE := "Entries you log on the Now tab will show up here."
const HISTORY_FILTER_EMPTY_MESSAGE := "No entries match this filter."
const HISTORY_FILTER_ALL := "All"

const ENTRY_DETAIL_NOTE_HEADING := "Note"
const ENTRY_DETAIL_TAGS_HEADING := "Tags"
const ENTRY_DETAIL_SAVE := "Save"
const ENTRY_DETAIL_SAVED := "Saved"
const ENTRY_DETAIL_DELETE := "Delete Entry"

const ENTRY_DETAIL_PHOTO_HEADING := "Photo"
const ENTRY_DETAIL_ADD_PHOTO := "Add a Photo"
const ENTRY_DETAIL_CHANGE_PHOTO := "Change Photo"
const ENTRY_DETAIL_TAKE_PHOTO := "Take Photo"
const ENTRY_DETAIL_CHOOSE_PHOTO := "Choose from Library"
const ENTRY_DETAIL_REMOVE_PHOTO := "Remove Photo"
const ENTRY_DETAIL_PHOTO_DENIED_TITLE := "Can't Access That"
const ENTRY_DETAIL_PHOTO_DENIED_MESSAGE := "Allow camera or photo library access in Settings to attach a photo to this moment."

const ENTRY_DETAIL_VOICE_HEADING := "Voice Note"
const ENTRY_DETAIL_RECORD_VOICE := "Record a Voice Note"
const ENTRY_DETAIL_STOP_RECORDING := "Stop Recording"
const ENTRY_DETAIL_RE_RECORD_VOICE := "Re-record"
const ENTRY_DETAIL_PLAY_VOICE := "Play"
const ENTRY_DETAIL_STOP_VOICE := "Stop"
const ENTRY_DETAIL_REMOVE_VOICE := "Remove Voice Note"
const ENTRY_DETAIL_MIC_DENIED_TITLE := "Can't Access Microphone"
const ENTRY_DETAIL_MIC_DENIED_MESSAGE := "Allow microphone access in Settings to record a voice note for this moment."
const DELETE_CONFIRM_TITLE := "Delete this entry?"
const DELETE_CONFIRM_MESSAGE := "This can't be undone."
const CANCEL := "Cancel"
const DELETE := "Delete"

const STATS_TITLE := "Stats"
const STATS_OVERVIEW_HEADING := "Overview"
const STATS_TOTAL_CHECK_INS := "Total check-ins"
const STATS_ACTIVE_DAYS := "Active days"
const STATS_AVG_INTENSITY := "Avg. intensity"
const STATS_BUSIEST_TIME := "Busiest time"
const STATS_MOOD_BREAKDOWN_HEADING := "Mood Breakdown"
const STATS_TOP_TAGS_HEADING := "Top Tags"
const STATS_EMPTY_TITLE := "Nothing to show yet"
const STATS_EMPTY_MESSAGE := "Log a few moods and your stats will appear here."

const SETTINGS_TITLE := "Settings"
const SETTINGS_SOUND_HEADING := "Sound & Haptics"
const SETTINGS_SOUND_LABEL := "Sound Effects"
const SETTINGS_HAPTICS_LABEL := "Haptic Feedback"
const SETTINGS_DATA_HEADING := "Data"
const SETTINGS_DATA_CAPTION := "The app is fully offline — this is the only way to back up or move your data. Photos and voice notes stay on this device and are not included."
const SETTINGS_EXPORT := "Copy Backup to Clipboard"
const SETTINGS_IMPORT := "Restore from Clipboard"
const SETTINGS_CLEAR := "Clear All Data"
const SETTINGS_EXPORTED_TITLE := "Backup Copied"
const SETTINGS_EXPORTED_MESSAGE := "Paste it somewhere safe (Notes, Files, a message to yourself) to keep it."
const SETTINGS_RESTORE_CONFIRM_TITLE := "Restore Backup?"
const SETTINGS_RESTORE_CONFIRM_MESSAGE := "This replaces everything currently in the app with what's on the clipboard."
const SETTINGS_RESTORE := "Restore"
const SETTINGS_RESTORED_TITLE := "Restored"
const SETTINGS_RESTORED_MESSAGE := "Your data has been restored."
const SETTINGS_RESTORE_ERROR_TITLE := "Couldn't Restore"
const SETTINGS_RESTORE_ERROR_MESSAGE := "That doesn't look like a Mood Ball Balance backup."
const SETTINGS_CLIPBOARD_EMPTY_MESSAGE := "Clipboard is empty."
const SETTINGS_CLEAR_CONFIRM_TITLE := "Clear All Data?"
const SETTINGS_CLEAR_CONFIRM_MESSAGE := "This permanently deletes everything you've logged. This can't be undone."
const SETTINGS_CLEARED_TITLE := "Cleared"
const SETTINGS_CLEARED_MESSAGE := "All data has been removed."
const OK := "OK"

const QUESTS_TITLE := "Quests"
const QUESTS_PREVIEW_HEADING := "Today's Quests"
const QUESTS_CLAIM := "Claim"
const QUESTS_CLAIMED := "Claimed"

const ATLAS_TITLE := "Star Atlas"
const ATLAS_CAPTION := "Spend Stardust to chart a constellation and reveal what it holds."
const ATLAS_LOCKED_NAME := "???"
const ATLAS_UNLOCK := "Chart"


static func check_ins_today(count: int) -> String:
	return "1 check-in today" if count == 1 else "%d check-ins today" % count


static func locked_message(days_logged: int, days_needed: int) -> String:
	return "Log at least %d different days this week to unlock your retrospective — %d so far." % [
		days_needed, days_logged,
	]


static func dip_prompt(weekday: String) -> String:
	return "There was a dip on %s — what happened?" % weekday


static func peak_prompt(weekday: String) -> String:
	return "There was a lift on %s — what went well?" % weekday


static func stardust_earned(amount: int) -> String:
	return "+%d Stardust" % amount


static func shop_locked(price: int) -> String:
	return "%d to unlock" % price


static func quests_completed_count(done: int, total: int) -> String:
	return "%d/%d done today" % [done, total]


static func atlas_price(price: int) -> String:
	return str(price)


static func streak_days(count: int) -> String:
	return "1 day streak" if count == 1 else "%d day streak" % count
