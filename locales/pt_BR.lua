-- ============================================================
-- O Elefante na Lua — Locale: Português Brasileiro (pt-BR)
-- ============================================================
local pt_BR = {}

pt_BR.strings = {
    -- Menu
    game_title = "O Elefante na Lua",
    game_subtitle = "PostgreSQL RPG",
    new_game = "▶ NOVO JOGO",
    continue_game = "▶ CONTINUAR",
    settings = "⚙ CONFIGURAÇÕES",
    about = "ℹ SOBRE",

    -- HUD
    player_name = "🐘 ELEFANTE",
    status_online = "● ONLINE",
    status_panic = "⚠ PANIC",
    status_stunned = "◉ STUNNED",
    level_prefix = "Nv.",

    -- Battle
    turn_prefix = "Turno",
    psql_title = "psql (15.4) — DIAGNÓSTICO",
    attack = "⚔️ ATACAR",
    defend = "🛡️ DEFENDER",
    item = "💊 ITEM",
    analyze = "🔍 ANALYZE",

    -- Feedback
    query_executed = "QUERY EXECUTADA!",
    syntax_error = "ERRO DE SINTAXE!",
    damage_to_enemy = " ao inimigo",
    damage_to_player = " ao Elefante",

    -- Results
    anomaly_resolved = "ANOMALIA RESOLVIDA!",
    server_stable = "Você derrotou %s! O servidor está estável.",
    database_crash = "DATABASE CRASH!",
    recovery_needed = "O Elefante caiu... O servidor precisa de recovery.",
    item_obtained = "Item Obtido:",
    continue_btn = "CONTINUAR →",

    -- Villain Select
    select_anomaly = "⚔️ SELECIONE A ANOMALIA",
    back = "← VOLTAR",

    -- Villains
    villain_bloat = "O Inchado",
    villain_bloat_desc = "Table Bloat / MVCC",
    villain_deadlock = "O Travador",
    villain_deadlock_desc = "Deadlocks",
    villain_checkpoint = "O Pico",
    villain_checkpoint_desc = "Checkpoint Spikes",
    villain_swarm = "A Enxurrada",
    villain_swarm_desc = "Connection Saturation",
    villain_wraparound = "O Espectro",
    villain_wraparound_desc = "XID Wraparound",
    villain_corruption = "A Corrupção",
    villain_corruption_desc = "Data Corruption",

    -- Settings
    language_label = "Idioma / Language:",
    crt_effect = "Efeito CRT:",
    close = "FECHAR",

    -- About
    about_text_1 = "O Elefante na Lua é um jogo educativo de RPG de turnos que ensina administração de PostgreSQL através de combate verbal.",
    about_text_2 = "Proteja a Lua (o servidor) das anomalias técnicas usando seu conhecimento de DBA!",
    about_version = "v1.0.0 — Feito com 🐘 e ☕",

    -- Inventory
    inventory_title = "📦 INVENTÁRIO",
    slot_attack = "⚔️ ATAQUE",
    slot_defense = "🛡️ DEFESA",
    slot_support = "💊 SUPORTE",
    empty_slot = "vazio",

    -- Items
    item_visibility_map = "Capa de Visibilidade",
    item_order_shield = "Escudo de Ordem",
    item_wal_battery = "Bateria de WAL",
    item_pgbouncer_helm = "PgBouncer Helm",
    item_hammer_64bit = "Martelo de 64-bits",
    item_checksum_scroll = "Pergaminho de Checksum",
    item_truth_lens = "Lente da Verdade",

    -- Misc
    locked = "🔒 BLOQUEADO",
    weakness_prefix = "Fraqueza: ",
    level_up = "LEVEL UP!",
    defend_text = "🛡️ DEFEND",
}

return pt_BR
