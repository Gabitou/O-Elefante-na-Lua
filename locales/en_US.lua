-- ============================================================
-- O Elefante na Lua — Locale: English (en-US)
-- ============================================================
local en_US = {}

en_US.strings = {
    -- Menu
    game_title = "The Elephant on the Moon",
    game_subtitle = "PostgreSQL RPG",
    new_game = "▶ NEW GAME",
    continue_game = "▶ CONTINUE",
    settings = "⚙ SETTINGS",
    about = "ℹ ABOUT",

    -- HUD
    player_name = "🐘 ELEPHANT",
    status_online = "● ONLINE",
    status_panic = "⚠ PANIC",
    status_stunned = "◉ STUNNED",
    level_prefix = "Lv.",

    -- Battle
    turn_prefix = "Turn",
    psql_title = "psql (15.4) — DIAGNOSTICS",
    attack = "⚔️ ATTACK",
    defend = "🛡️ DEFEND",
    item = "💊 ITEM",
    analyze = "🔍 ANALYZE",

    -- Feedback
    query_executed = "QUERY EXECUTED!",
    syntax_error = "SYNTAX ERROR!",
    damage_to_enemy = " to enemy",
    damage_to_player = " to Elephant",

    -- Results
    anomaly_resolved = "ANOMALY RESOLVED!",
    server_stable = "You defeated %s! The server is stable.",
    database_crash = "DATABASE CRASH!",
    recovery_needed = "The Elephant has fallen... The server needs recovery.",
    item_obtained = "Item Obtained:",
    continue_btn = "CONTINUE →",

    -- Villain Select
    select_anomaly = "⚔️ SELECT ANOMALY",
    back = "← BACK",

    -- Villains
    villain_bloat = "The Bloated",
    villain_bloat_desc = "Table Bloat / MVCC",
    villain_deadlock = "The Locker",
    villain_deadlock_desc = "Deadlocks",
    villain_checkpoint = "The Spike",
    villain_checkpoint_desc = "Checkpoint Spikes",
    villain_swarm = "The Swarm",
    villain_swarm_desc = "Connection Saturation",
    villain_wraparound = "The Wraith",
    villain_wraparound_desc = "XID Wraparound",
    villain_corruption = "The Corruptor",
    villain_corruption_desc = "Data Corruption",

    -- Settings
    language_label = "Language / Idioma:",
    crt_effect = "CRT Effect:",
    close = "CLOSE",

    -- About
    about_text_1 = "The Elephant on the Moon is an educational turn-based RPG that teaches PostgreSQL administration through verbal combat.",
    about_text_2 = "Protect the Moon (the server) from technical anomalies using your DBA knowledge!",
    about_version = "v1.0.0 — Made with 🐘 and ☕",

    -- Inventory
    inventory_title = "📦 INVENTORY",
    slot_attack = "⚔️ ATTACK",
    slot_defense = "🛡️ DEFENSE",
    slot_support = "💊 SUPPORT",
    empty_slot = "empty",

    -- Items
    item_visibility_map = "Visibility Map Cape",
    item_order_shield = "Order Shield",
    item_wal_battery = "WAL Battery",
    item_pgbouncer_helm = "PgBouncer Helm",
    item_hammer_64bit = "64-bit Hammer",
    item_checksum_scroll = "Checksum Scroll",
    item_truth_lens = "Truth Lens",

    -- Misc
    locked = "🔒 LOCKED",
    weakness_prefix = "Weakness: ",
    level_up = "LEVEL UP!",
    defend_text = "🛡️ DEFEND",
}

return en_US
