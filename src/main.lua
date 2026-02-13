-- ============================================================
-- O Elefante na Lua — Main Entry Point
-- Runs in browser via Fengari-web
-- ============================================================

local js = require("js")
local window = js.global
local document = window.document

-- ============================================================
-- MODULE LOADER (simulates require for Fengari-web)
-- ============================================================
local modules = {}

local function load_module(name)
    if modules[name] then return modules[name] end
    -- Modules will be registered via register_module
    error("Module not found: " .. name)
end

local function register_module(name, mod)
    modules[name] = mod
end

-- Make globally accessible for other scripts
window.__game_modules = {
    load = load_module,
    register = register_module,
}

-- ============================================================
-- GAME STATE MACHINE
-- ============================================================
local GameState = {
    LOADING = "loading",
    MENU = "menu",
    VILLAIN_SELECT = "villain_select",
    BATTLE = "battle",
    VICTORY = "victory",
    DEFEAT = "defeat",
    SETTINGS = "settings",
    ABOUT = "about",
    INVENTORY = "inventory",
}

-- ============================================================
-- CORE GAME OBJECT
-- ============================================================
local Game = {}
Game.__index = Game

function Game:new()
    local self = setmetatable({}, Game)
    self.state = GameState.LOADING
    self.canvas = nil
    self.ctx = nil
    self.player = nil
    self.current_enemy = nil
    self.battle_manager = nil
    self.locale = "pt_BR"
    self.frame_count = 0
    self.last_time = 0
    self.defeated_villains = {}
    self.crt_enabled = true
    return self
end

function Game:init()
    -- Get canvas and context
    self.canvas = document:getElementById("game-canvas")
    self.ctx = self.canvas:getContext("2d")

    -- Initialize player
    self:init_player()

    -- Load saved state
    self:load_state()

    -- Set up UI event handlers
    self:setup_ui()

    -- Transition to menu
    self:change_state(GameState.MENU)

    -- Start game loop
    self:start_loop()

    window.console:log("[O Elefante na Lua] Initialized successfully!")
end

-- ============================================================
-- PLAYER INITIALIZATION
-- ============================================================
function Game:init_player()
    self.player = {
        name = "Elefante",
        hp = 100,
        max_hp = 100,
        xp = 0,
        level = 1,
        -- Technical attributes
        throughput = 10,   -- Attack (query processing)
        conformity = 5,    -- Defense (error resistance)
        latency = 1,       -- Speed modifier
        -- Status
        status = "NORMAL", -- NORMAL, PANIC, STUNNED, DEFENDING
        status_turns = 0,
        -- Equipment slots
        equipment = {
            attack = nil,
            defense = nil,
            support = nil,
        },
        -- Inventory (collected items)
        inventory = {},
        -- Consecutive errors counter
        consecutive_errors = 0,
    }
end

-- ============================================================
-- PROGRESSION
-- ============================================================
function Game:next_level_xp(level)
    return 500 * (level ^ 2) - (500 * level)
end

function Game:check_level_up()
    local needed = self:next_level_xp(self.player.level + 1)
    if self.player.xp >= needed then
        self.player.level = self.player.level + 1
        self.player.max_hp = self.player.max_hp + 10
        self.player.hp = self.player.max_hp
        self.player.throughput = self.player.throughput + 2
        self.player.conformity = self.player.conformity + 1
        self:update_hud()
        self:show_floating_text("LEVEL UP!", "heal", 480, 270)
        window.console:log("[Level Up] Nivel " .. self.player.level)
        return true
    end
    return false
end

-- ============================================================
-- STATE MANAGEMENT
-- ============================================================
function Game:change_state(new_state)
    window.console:log("[State] " .. self.state .. " -> " .. new_state)
    self.state = new_state
    self:render_ui()
end

-- ============================================================
-- UI HELPERS
-- ============================================================
function Game:show_panel(panel_id)
    -- Hide all panels first
    local panels = {"main-menu", "question-dialog", "feedback-popup",
                    "inventory-panel", "settings-panel", "about-panel",
                    "villain-select", "result-screen"}
    for _, id in ipairs(panels) do
        local el = document:getElementById(id)
        if el then
            el.classList:add("hidden")
        end
    end

    -- Show overlay and target panel
    local overlay = document:getElementById("ui-overlay")
    overlay.classList:remove("hidden")

    if panel_id then
        local panel = document:getElementById(panel_id)
        if panel then
            panel.classList:remove("hidden")
        end
    end
end

function Game:hide_overlay()
    local overlay = document:getElementById("ui-overlay")
    overlay.classList:add("hidden")
end

function Game:show_action_bar(visible)
    local bar = document:getElementById("action-bar")
    if visible then
        bar.classList:remove("hidden")
    else
        bar.classList:add("hidden")
    end
end

function Game:update_hud()
    local p = self.player
    -- HP
    local hp_pct = (p.hp / p.max_hp) * 100
    local hp_fill = document:getElementById("hp-bar-fill")
    hp_fill.style.width = hp_pct .. "%"
    hp_fill.classList:remove("low", "mid")
    if hp_pct <= 25 then hp_fill.classList:add("low")
    elseif hp_pct <= 50 then hp_fill.classList:add("mid") end

    document:getElementById("hp-text").textContent = p.hp .. " / " .. p.max_hp

    -- XP
    local next_xp = self:next_level_xp(p.level + 1)
    local xp_pct = next_xp > 0 and ((p.xp / next_xp) * 100) or 0
    document:getElementById("xp-bar-fill").style.width = math.min(xp_pct, 100) .. "%"
    document:getElementById("xp-text").textContent = "XP: " .. p.xp .. " / " .. next_xp

    -- Level
    document:getElementById("hud-level").textContent = "Nv. " .. p.level

    -- Status
    local status_el = document:getElementById("hud-status-text")
    if p.status == "PANIC" then
        status_el.textContent = "⚠ PANIC"
        status_el.className = "hud-label status-panic"
    elseif p.status == "STUNNED" then
        status_el.textContent = "◉ STUNNED"
        status_el.className = "hud-label status-stunned"
    else
        status_el.textContent = "● ONLINE"
        status_el.className = "hud-label status-normal"
    end
end

function Game:update_enemy_hud(enemy)
    if not enemy then
        document:getElementById("hud-enemy-name").textContent = "❓ ???"
        document:getElementById("enemy-hp-text").textContent = "--- / ---"
        document:getElementById("enemy-hp-bar-fill").style.width = "100%"
        document:getElementById("hud-enemy-phase").textContent = ""
        return
    end
    document:getElementById("hud-enemy-name").textContent = enemy.emoji .. " " .. enemy.name
    local pct = (enemy.hp / enemy.max_hp) * 100
    document:getElementById("enemy-hp-bar-fill").style.width = pct .. "%"
    document:getElementById("enemy-hp-text").textContent = enemy.hp .. " / " .. enemy.max_hp
    if enemy.phase_text then
        document:getElementById("hud-enemy-phase").textContent = enemy.phase_text
    end
end

function Game:show_floating_text(text, kind, x, y)
    local container = document:getElementById("floating-text-container")
    local el = document:createElement("div")
    el.className = "floating-text " .. (kind or "damage")
    el.textContent = text
    el.style.left = x .. "px"
    el.style.top = y .. "px"
    container:appendChild(el)
    window:setTimeout(function()
        if el.parentNode then el.parentNode:removeChild(el) end
    end, 1500)
end

-- ============================================================
-- UI RENDERING PER STATE
-- ============================================================
function Game:render_ui()
    if self.state == GameState.MENU then
        self:show_panel("main-menu")
        self:show_action_bar(false)
        -- Enable continue if save exists
        local saved = window.localStorage:getItem("elefante_save")
        local btn = document:getElementById("btn-continue")
        btn.disabled = (saved == nil or saved == js.null)

    elseif self.state == GameState.VILLAIN_SELECT then
        self:render_villain_select()
        self:show_panel("villain-select")
        self:show_action_bar(false)

    elseif self.state == GameState.BATTLE then
        self:hide_overlay()
        self:show_action_bar(true)

    elseif self.state == GameState.SETTINGS then
        self:show_panel("settings-panel")

    elseif self.state == GameState.ABOUT then
        self:show_panel("about-panel")

    elseif self.state == GameState.INVENTORY then
        self:render_inventory_ui()
        self:show_panel("inventory-panel")

    elseif self.state == GameState.VICTORY then
        self:show_panel("result-screen")

    elseif self.state == GameState.DEFEAT then
        self:show_panel("result-screen")
    end

    self:update_hud()
end

-- ============================================================
-- VILLAIN SELECT RENDERING
-- ============================================================
function Game:render_villain_select()
    local villains = self:get_villain_list()
    local grid = document:getElementById("villain-list")
    grid.innerHTML = ""

    for i, v in ipairs(villains) do
        local card = document:createElement("div")
        card.className = "villain-card"

        local defeated = self.defeated_villains[v.id] or false
        local locked = v.requires and not self.defeated_villains[v.requires]

        if defeated then card.classList:add("defeated") end
        if locked then card.classList:add("locked") end

        card.innerHTML = '<span class="villain-emoji">' .. v.emoji .. '</span>'
            .. '<div class="villain-name">' .. v.name .. '</div>'
            .. '<div class="villain-desc">' .. v.desc .. '</div>'

        if not locked then
            local vid = v.id
            card:addEventListener("click", function()
                self:start_battle(vid)
            end)
        end

        grid:appendChild(card)
    end
end

function Game:get_villain_list()
    return {
        { id="bloat", emoji="🟢", name="O Inchado", desc="Table Bloat / MVCC", requires=nil },
        { id="deadlock", emoji="🔗", name="O Travador", desc="Deadlocks", requires=nil },
        { id="checkpoint", emoji="⚡", name="O Pico", desc="Checkpoint Spikes", requires="bloat" },
        { id="swarm", emoji="🐝", name="A Enxurrada", desc="Connection Saturation", requires="bloat" },
        { id="wraparound", emoji="👻", name="O Espectro", desc="XID Wraparound", requires="checkpoint" },
        { id="corruption", emoji="💀", name="A Corrupção", desc="Data Corruption", requires="wraparound" },
    }
end

-- ============================================================
-- BATTLE SYSTEM (inline for Sprint 1-4)
-- ============================================================
function Game:start_battle(villain_id)
    window.console:log("[Battle] Starting vs " .. villain_id)
    local enemy = self:create_enemy(villain_id)
    self.current_enemy = enemy
    self.battle_turn = 1
    self.battle_phase = "player"
    self:update_enemy_hud(enemy)
    self:change_state(GameState.BATTLE)
end

function Game:create_enemy(id)
    local enemies = {
        bloat = { id="bloat", name="O Inchado", emoji="🟢", hp=200, max_hp=200, base_hp=200,
            attack=8, defense=3, complexity=3, phase=1, phase_text="Fase: Acúmulo",
            weakness="vacuum", drop="visibility_map",
            passive = function(self_e) self_e.max_hp=math.floor(self_e.max_hp*1.05); self_e.hp=math.min(self_e.hp+10,self_e.max_hp) end },
        deadlock = { id="deadlock", name="O Travador", emoji="🔗", hp=180, max_hp=180, base_hp=180,
            attack=12, defense=4, complexity=4, phase=1, phase_text="Circular Wait",
            weakness="locks", drop="order_shield",
            locked_action = nil, lock_heal_turns = 0 },
        checkpoint = { id="checkpoint", name="O Pico", emoji="⚡", hp=250, max_hp=250, base_hp=250,
            attack=5, defense=5, complexity=5, phase=1, phase_text="Fase: Write (1/4)",
            weakness="wal", drop="wal_battery", cycle_turn=1 },
        swarm = { id="swarm", name="A Enxurrada", emoji="🐝", hp=100, max_hp=100, base_hp=100,
            attack=3, defense=1, complexity=4, phase=1, phase_text="Conexões: 1",
            weakness="pooling", drop="pgbouncer_helm", copies=1 },
        wraparound = { id="wraparound", name="O Espectro", emoji="👻", hp=300, max_hp=300, base_hp=300,
            attack=0, defense=6, complexity=6, phase=1, phase_text="XIDs restantes: 20",
            weakness="freeze", drop="hammer_64bit", xid_counter=20 },
        corruption = { id="corruption", name="A Corrupção", emoji="💀", hp=500, max_hp=500, base_hp=500,
            attack=15, defense=7, complexity=8, phase=1, phase_text="Integridade: ???",
            weakness="checksums", drop="checksum_scroll", corrupts=true },
    }
    return enemies[id]
end

-- ============================================================
-- QUESTION SYSTEM (inline seed data)
-- ============================================================
function Game:get_questions(villain_id)
    local q = {}
    if villain_id == "bloat" then
        q = {
            { text="Ao executar UPDATE em 1 milhão de linhas, o que acontece com o espaço em disco?",
              options={"O espaço diminui","Permanece o mesmo","O espaço aumenta (novas versões criadas)","O PostgreSQL compacta automaticamente"},
              correct=3, feedback="PostgreSQL usa MVCC. Updates são Insert + Delete lógico.", topic="mvcc" },
            { text="Qual coluna de sistema indica a visibilidade de uma linha para a transação atual?",
              options={"row_id","visibility_flag","xmin e xmax","tuple_status"},
              correct=3, feedback="xmin marca a transação que inseriu, xmax a que deletou/atualizou.", topic="mvcc" },
            { text="Qual a diferença nuclear entre VACUUM e VACUUM FULL?",
              options={"VACUUM é mais rápido","VACUUM recupera espaço interno; VACUUM FULL reescreve a tabela com lock exclusivo","São iguais","VACUUM FULL não bloqueia"},
              correct=2, feedback="VACUUM FULL exige AccessExclusiveLock, parando operações.", topic="vacuum" },
            { text="Como diagnosticar a densidade exata de tuplas mortas?",
              options={"SELECT count(*) FROM tabela","EXPLAIN ANALYZE","Extensão pgstattuple","pg_stat_activity"},
              correct=3, feedback="pgstattuple mostra dead tuples, free space e fragmentação.", topic="vacuum" },
            { text="O índice tem 90% de bloat, mas a tabela está ok. Por quê?",
              options={"Bug do PostgreSQL","Índices B-tree sofrem splits que deixam espaço vazio difícil de reutilizar","Falta de REINDEX","Tabela está corrompida"},
              correct=2, feedback="Inserções em páginas cheias causam divisões (splits) com espaço desperdiçado.", topic="bloat" },
        }
    elseif villain_id == "deadlock" then
        q = {
            { text="O que caracteriza um deadlock no PostgreSQL?",
              options={"Uma query lenta","Duas transações esperando recursos uma da outra em ciclo","Lock timeout","Muitas conexões"},
              correct=2, feedback="Deadlock é um ciclo de dependência mútua entre transações.", topic="locks" },
            { text="Como o PostgreSQL resolve um deadlock detectado?",
              options={"Mata ambas as transações","Espera indefinidamente","Aborta uma das transações","Reinicia o servidor"},
              correct=3, feedback="O detector de deadlock aborta a transação mais recente/barata.", topic="locks" },
            { text="Qual modo de lock permite leituras simultâneas mas bloqueia escritas?",
              options={"AccessExclusiveLock","RowExclusiveLock","ShareLock","NoLock"},
              correct=3, feedback="ShareLock permite SELECT concorrente mas bloqueia UPDATE/DELETE.", topic="locks" },
            { text="Qual a melhor estratégia para prevenir deadlocks?",
              options={"Usar LOCK TABLE sempre","Acessar tabelas sempre na mesma ordem","Desativar locks","Usar READ UNCOMMITTED"},
              correct=2, feedback="Consistência na ordem de acesso elimina ciclos de dependência.", topic="locks" },
        }
    elseif villain_id == "checkpoint" then
        q = {
            { text="O log diz 'checkpoints are occurring too frequently'. O que significa?",
              options={"Disco cheio","WAL gerado encheu max_wal_size antes do checkpoint_timeout","CPU sobrecarregada","Bug do PostgreSQL"},
              correct=2, feedback="O volume de WAL excedeu max_wal_size antes do tempo configurado.", topic="wal" },
            { text="Como suavizar o pico de I/O durante checkpoint?",
              options={"fsync = off","Desligar WAL","Aumentar checkpoint_completion_target (ex: 0.9)","Reduzir shared_buffers"},
              correct=3, feedback="Espalha a escrita das páginas sujas ao longo do tempo.", topic="wal" },
            { text="Por que o WAL cresce muito após cada checkpoint?",
              options={"Bug do PostgreSQL","Full Page Writes para consistência contra falhas parciais","Logs excessivos","Conexões demais"},
              correct=2, feedback="FPW garante que páginas parcialmente escritas possam ser reconstruídas.", topic="wal" },
            { text="Aumentar o tempo entre checkpoints melhora performance, mas qual o risco?",
              options={"Nenhum","Aumenta o RTO (tempo de recovery após crash)","Corrupção de dados","Perda de WAL"},
              correct=2, feedback="Mais WAL para aplicar = recovery mais demorado.", topic="wal" },
        }
    elseif villain_id == "swarm" then
        q = {
            { text="Por que não configurar max_connections=10000 em servidor com 64GB RAM?",
              options={"Não há limite","Context switching e contenção de locks degradam exponencialmente","O PostgreSQL não permite","Falta de disco"},
              correct=2, feedback="Cada conexão custa memória e CPU. O overhead cresce exponencialmente.", topic="connections" },
            { text="Qual ferramenta padrão para mitigar excesso de conexões?",
              options={"pg_dump","PgBouncer (Transaction Pooling)","pg_restore","psql"},
              correct=2, feedback="PgBouncer multiplexa conexões reais, reduzindo consumo.", topic="pooling" },
            { text="Qual visão do sistema revela conexões ociosas?",
              options={"pg_stat_replication","pg_stat_bgwriter","pg_stat_activity filtrando state='idle'","pg_catalog"},
              correct=3, feedback="pg_stat_activity mostra o estado de cada backend.", topic="connections" },
            { text="Qual a fórmula ideal para o tamanho do connection pool?",
              options={"max_connections / 2","(Core_Count * 2) + Effective_Spindle_Count","RAM / 100MB","Ilimitado"},
              correct=2, feedback="Mais conexões que isso raramente melhora a performance.", topic="pooling" },
        }
    elseif villain_id == "wraparound" then
        q = {
            { text="O que acontece se o contador de XIDs der a volta sem congelamento?",
              options={"Nada","Transações antigas ficam invisíveis; o banco desliga para se proteger","Performance degrada","Apenas warning no log"},
              correct=2, feedback="O PostgreSQL desliga preventivamente para evitar perda catastrófica.", topic="freeze" },
            { text="Qual consulta mostra a distância para o wraparound?",
              options={"SELECT version()","Monitorar age(datfrozenxid) vs 2 bilhões","EXPLAIN ANALYZE","pg_stat_bgwriter"},
              correct=2, feedback="age(datfrozenxid) mostra quantas transações faltam para o limite.", topic="freeze" },
            { text="O autovacuum não está congelando linhas. O que pode estar bloqueando?",
              options={"Falta de disco","Transações longas abertas, slots de replicação órfãos","CPU alta","Muitos índices"},
              correct=2, feedback="Long-running transactions e slots órfãos impedem o avanço do horizonte.", topic="freeze" },
            { text="Qual parâmetro define quando o autovacuum de emergência entra em ação?",
              options={"autovacuum_naptime","autovacuum_freeze_max_age","vacuum_cost_delay","maintenance_work_mem"},
              correct=2, feedback="Padrão ~200M, mas o limite físico do XID é 2 bilhões.", topic="freeze" },
        }
    elseif villain_id == "corruption" then
        q = {
            { text="Recebi 'invalid page in block'. Isso é bug do PostgreSQL?",
              options={"Sim, sempre","Provavelmente não; indica corrupção de hardware (disco/memória)","É um warning normal","Falta de permissão"},
              correct=2, feedback="Geralmente hardware defeituoso ou filesystem corrompido.", topic="corruption" },
            { text="Como ativar proteção contra corrupção silenciosa?",
              options={"fsync=off","initdb -k ou pg_checksums para ativar checksums","Mais RAM","RAID 0"},
              correct=2, feedback="Checksums detectam bits corrompidos nas páginas de dados.", topic="checksums" },
            { text="Tenho uma linha corrompida travando o VACUUM. Como remover?",
              options={"DROP TABLE","heap_force_kill (pg_surgery) ou DELETE pelo ctid","TRUNCATE","Reiniciar o servidor"},
              correct=2, feedback="pg_surgery permite cirurgia de dados, assumindo perda controlada.", topic="corruption" },
            { text="O banco não sobe. Devo usar pg_resetwal?",
              options={"Sim, sempre","NUNCA, exceto como última opção antes de descartar o banco","É seguro","Usar pg_restore"},
              correct=2, feedback="pg_resetwal quebra a consistência transacional. Último recurso absoluto.", topic="corruption" },
        }
    end
    return q
end

-- ============================================================
-- BATTLE ACTIONS
-- ============================================================
function Game:player_attack()
    if self.battle_phase ~= "player" then return end
    local questions = self:get_questions(self.current_enemy.id)
    if #questions == 0 then return end

    -- Pick a random question
    local qi = math.random(1, #questions)
    local q = questions[qi]

    -- Show question dialog
    self:show_question(q)
end

function Game:show_question(question)
    self:show_panel("question-dialog")
    document:getElementById("question-text").textContent = question.text
    document:getElementById("turn-counter").textContent = "Turno " .. self.battle_turn

    for i = 0, 3 do
        local btn = document:getElementById("answer-" .. i)
        local labels = {"A) ", "B) ", "C) ", "D) "}
        btn.textContent = labels[i+1] .. question.options[i+1]
        btn.disabled = false
        btn.className = "answer-btn"

        -- Check deadlock lock
        if self.current_enemy.id == "deadlock" and self.current_enemy.locked_action == i then
            btn.disabled = true
            btn.textContent = labels[i+1] .. "🔒 BLOQUEADO"
        end

        local idx = i + 1
        btn.onclick = function()
            self:process_answer(question, idx)
        end
    end

    -- Show hint if player has "Lente da Verdade"
    local hint_el = document:getElementById("question-hint")
    if self:has_item("truth_lens") then
        hint_el.textContent = "💡 Dica: Tópico — " .. question.topic
    else
        hint_el.textContent = ""
    end
end

function Game:process_answer(question, chosen)
    -- Disable buttons
    for i = 0, 3 do
        document:getElementById("answer-" .. i).disabled = true
    end

    local correct = (chosen == question.correct)
    local correct_btn = document:getElementById("answer-" .. (question.correct - 1))
    correct_btn.classList:add("correct")

    if not correct then
        local wrong_btn = document:getElementById("answer-" .. (chosen - 1))
        wrong_btn.classList:add("wrong")
    end

    -- Delay then show feedback
    window:setTimeout(function()
        self:apply_answer_result(correct, question)
    end, 800)
end

function Game:apply_answer_result(correct, question)
    local enemy = self.current_enemy
    local player = self.player

    if correct then
        player.consecutive_errors = 0

        -- Calculate damage
        local knowledge = 5 + player.level
        local damage = math.max(1, (knowledge * 4) - (enemy.complexity * 2))
        damage = math.floor(damage * 1.5) -- correct multiplier

        -- Apply equipment bonuses
        if player.equipment.attack then
            damage = damage + (player.equipment.attack.bonus or 0)
        end

        -- Weakness bonus
        if question.topic == enemy.weakness then
            damage = damage * 2
            self:show_floating_text("FRAQUEZA! x2", "critical", 700, 200)
        end

        enemy.hp = math.max(0, enemy.hp - damage)
        self:show_floating_text("-" .. damage, "damage", 700, 250)
        self:update_enemy_hud(enemy)

        -- XP gain
        player.xp = player.xp + (10 + enemy.complexity * 5)
        self:check_level_up()

        -- Show feedback
        self:show_feedback(true, question.feedback, damage)
    else
        player.consecutive_errors = player.consecutive_errors + 1

        -- Self damage
        local self_damage = math.floor(player.max_hp * 0.1)
        player.hp = math.max(0, player.hp - self_damage)
        self:show_floating_text("-" .. self_damage, "damage", 200, 200)

        -- Panic status after 3 consecutive errors
        if player.consecutive_errors >= 3 then
            player.status = "PANIC"
            player.status_turns = 3
        end

        self:show_feedback(false, question.feedback, self_damage)
    end

    self:update_hud()
end

function Game:show_feedback(success, detail, amount)
    self:show_panel("feedback-popup")
    local icon = document:getElementById("feedback-icon")
    local text = document:getElementById("feedback-text")
    local det = document:getElementById("feedback-detail")

    if success then
        icon.textContent = "✓"
        icon.className = "feedback-icon success"
        text.textContent = "QUERY EXECUTADA!"
        text.style.color = "#00ff88"
        det.textContent = detail .. " (-" .. amount .. " ao inimigo)"
    else
        icon.textContent = "✗"
        icon.className = "feedback-icon failure"
        text.textContent = "ERRO DE SINTAXE!"
        text.style.color = "#ff3b5c"
        det.textContent = detail .. " (-" .. amount .. " ao Elefante)"
    end

    document:getElementById("feedback-continue").onclick = function()
        self:end_player_turn()
    end
end

function Game:end_player_turn()
    local enemy = self.current_enemy

    -- Check enemy death
    if enemy.hp <= 0 then
        self:battle_victory()
        return
    end

    -- Enemy turn
    self.battle_phase = "enemy"
    self:enemy_turn()
end

-- ============================================================
-- ENEMY TURN
-- ============================================================
function Game:enemy_turn()
    local enemy = self.current_enemy
    local player = self.player

    -- Apply enemy passive
    if enemy.passive then
        enemy.passive(enemy)
        self:update_enemy_hud(enemy)
    end

    -- Villain-specific mechanics
    local damage = enemy.attack

    if enemy.id == "bloat" then
        -- Slow debuff
        player.latency = player.latency + 0.1
        enemy.phase_text = "Dead Tuples: " .. math.floor((enemy.max_hp - enemy.base_hp))

    elseif enemy.id == "deadlock" then
        -- Lock random action button
        enemy.locked_action = math.random(0, 3)
        enemy.phase_text = "Locked: Opção " .. (enemy.locked_action + 1)
        -- Exclusive Lock: block items
        if enemy.lock_heal_turns and enemy.lock_heal_turns > 0 then
            enemy.lock_heal_turns = enemy.lock_heal_turns - 1
        elseif math.random() > 0.6 then
            enemy.lock_heal_turns = 3
            enemy.phase_text = enemy.phase_text .. " | Itens bloqueados!"
        end

    elseif enemy.id == "checkpoint" then
        -- 4-turn cycle
        enemy.cycle_turn = ((enemy.cycle_turn or 0) % 4) + 1
        if enemy.cycle_turn == 4 then
            damage = enemy.attack * 5 -- massive burst
            enemy.phase_text = "⚡ FLUSH! Dano massivo!"
            -- Check if player is defending
            if player.status == "DEFENDING" then
                damage = math.floor(damage * 0.3)
                enemy.phase_text = "Flush absorvido pelo Buffer!"
            end
        else
            damage = 0
            enemy.phase_text = "Fase: Write (" .. enemy.cycle_turn .. "/4)"
        end

    elseif enemy.id == "swarm" then
        -- Duplicate
        enemy.copies = math.min(enemy.copies * 2, 64)
        -- Cap via PgBouncer
        local effective = enemy.copies
        if self:has_item("pgbouncer_helm") then
            effective = math.min(effective, 4)
        end
        damage = enemy.attack * effective
        enemy.phase_text = "Conexões: " .. enemy.copies .. " (efetivas: " .. effective .. ")"

    elseif enemy.id == "wraparound" then
        -- Counter attack
        enemy.xid_counter = (enemy.xid_counter or 20) - 1
        enemy.phase_text = "XIDs restantes: " .. enemy.xid_counter
        damage = 0
        if enemy.xid_counter <= 0 then
            -- Instant game over
            player.hp = 0
            self:show_floating_text("SHUTDOWN!", "critical", 400, 270)
        end

    elseif enemy.id == "corruption" then
        -- Random extra damage
        damage = enemy.attack + math.random(0, 10)
        if math.random() > 0.7 then
            -- Corrupt a random inventory item
            enemy.phase_text = "⚠ Item corrompido por 2 turnos!"
        end
    end

    -- Apply defense
    if player.equipment.defense then
        damage = math.max(0, damage - (player.equipment.defense.bonus or 0))
    end
    damage = math.max(0, damage - player.conformity)

    -- Panic doubles damage
    if player.status == "PANIC" then
        damage = damage * 2
    end

    -- Apply damage
    if damage > 0 then
        player.hp = math.max(0, player.hp - damage)
        self:show_floating_text("-" .. damage, "damage", 200, 250)
        -- Shake screen
        local area = document:getElementById("game-area")
        area.classList:add("shake")
        window:setTimeout(function() area.classList:remove("shake") end, 500)
    end

    -- Update status turns
    if player.status_turns and player.status_turns > 0 then
        player.status_turns = player.status_turns - 1
        if player.status_turns <= 0 then
            player.status = "NORMAL"
        end
    end

    self:update_hud()
    self:update_enemy_hud(enemy)

    -- Check player death
    if player.hp <= 0 then
        self:battle_defeat()
        return
    end

    -- Next player turn
    self.battle_turn = self.battle_turn + 1
    self.battle_phase = "player"
    self:hide_overlay()
end

-- ============================================================
-- BATTLE RESULTS
-- ============================================================
function Game:battle_victory()
    local enemy = self.current_enemy
    self.defeated_villains[enemy.id] = true

    -- Drop item
    local item = self:get_drop_item(enemy.drop)

    local title = document:getElementById("result-title")
    title.textContent = "ANOMALIA RESOLVIDA!"
    title.className = "result-title victory"

    document:getElementById("result-text").textContent =
        "Você derrotou " .. enemy.name .. "! O servidor está estável."

    if item then
        document:getElementById("result-loot").classList:remove("hidden")
        document:getElementById("loot-item").textContent = item.emoji .. " " .. item.name
        table.insert(self.player.inventory, item)
    end

    document:getElementById("btn-result-continue").onclick = function()
        self.current_enemy = nil
        self:update_enemy_hud(nil)
        self:save_state()
        self:change_state(GameState.VILLAIN_SELECT)
    end

    self:show_panel("result-screen")
    self:show_action_bar(false)
end

function Game:battle_defeat()
    local title = document:getElementById("result-title")
    title.textContent = "DATABASE CRASH!"
    title.className = "result-title defeat"

    document:getElementById("result-text").textContent =
        "O Elefante caiu... O servidor precisa de recovery."
    document:getElementById("result-loot").classList:add("hidden")

    document:getElementById("btn-result-continue").onclick = function()
        -- Restore player HP partially
        self.player.hp = math.floor(self.player.max_hp * 0.5)
        self.player.status = "NORMAL"
        self.current_enemy = nil
        self:update_enemy_hud(nil)
        self:change_state(GameState.VILLAIN_SELECT)
    end

    self:show_panel("result-screen")
    self:show_action_bar(false)
end

-- ============================================================
-- ITEMS
-- ============================================================
function Game:get_drop_item(item_id)
    local items = {
        visibility_map = { id="visibility_map", name="Capa de Visibilidade", emoji="👁️",
            slot="defense", bonus=3, desc="Visibility Map — +3 Defesa contra ataques lentos" },
        order_shield = { id="order_shield", name="Escudo de Ordem", emoji="🛡️",
            slot="defense", bonus=4, desc="Previne atordoamentos (Stuns)" },
        wal_battery = { id="wal_battery", name="Bateria de WAL", emoji="🔋",
            slot="support", bonus=5, desc="Absorve dano e converte em throughput" },
        pgbouncer_helm = { id="pgbouncer_helm", name="PgBouncer Helm", emoji="⛑️",
            slot="support", bonus=0, desc="Limita dano máximo por turno (cap conexões)" },
        hammer_64bit = { id="hammer_64bit", name="Martelo de 64-bits", emoji="🔨",
            slot="attack", bonus=8, desc="Item lendário que ignora armadura inimiga" },
        checksum_scroll = { id="checksum_scroll", name="Pergaminho de Checksum", emoji="📜",
            slot="support", bonus=0, desc="Previne morte instantânea por corrupção" },
        truth_lens = { id="truth_lens", name="Lente da Verdade", emoji="🔍",
            slot="support", bonus=0, desc="pg_stat_statements — Revela dicas sobre perguntas" },
    }
    return items[item_id]
end

function Game:has_item(item_id)
    -- Check equipment
    for _, slot in pairs(self.player.equipment) do
        if slot and slot.id == item_id then return true end
    end
    -- Check inventory
    for _, item in ipairs(self.player.inventory) do
        if item.id == item_id then return true end
    end
    return false
end

-- ============================================================
-- INVENTORY UI
-- ============================================================
function Game:render_inventory_ui()
    local eq = self.player.equipment
    for _, slot_name in ipairs({"attack", "defense", "support"}) do
        local el = document:getElementById("slot-" .. slot_name .. "-item")
        if eq[slot_name] then
            el.textContent = eq[slot_name].emoji .. " " .. eq[slot_name].name
        else
            el.textContent = "vazio"
        end
    end

    local list = document:getElementById("item-list")
    list.innerHTML = ""
    for i, item in ipairs(self.player.inventory) do
        local div = document:createElement("div")
        div.className = "villain-card" -- reuse styling
        div.textContent = item.emoji .. " " .. item.name .. " [" .. item.slot .. "]"
        div.title = item.desc
        local idx = i
        div:addEventListener("click", function()
            self:equip_item(idx)
        end)
        list:appendChild(div)
    end
end

function Game:equip_item(index)
    local item = self.player.inventory[index]
    if not item then return end

    -- Unequip current in that slot
    local old = self.player.equipment[item.slot]
    if old then
        table.insert(self.player.inventory, old)
    end

    self.player.equipment[item.slot] = item
    table.remove(self.player.inventory, index)
    self:render_inventory_ui()
    self:update_hud()
end

-- ============================================================
-- PERSISTENCE (localStorage)
-- ============================================================
function Game:save_state()
    local data = {
        hp = self.player.hp,
        max_hp = self.player.max_hp,
        xp = self.player.xp,
        level = self.player.level,
        throughput = self.player.throughput,
        conformity = self.player.conformity,
        defeated = {},
        locale = self.locale,
    }
    for k, v in pairs(self.defeated_villains) do
        table.insert(data.defeated, k)
    end

    -- Serialize manually (Fengari doesn't have json natively)
    local parts = {}
    table.insert(parts, '"hp":' .. data.hp)
    table.insert(parts, '"max_hp":' .. data.max_hp)
    table.insert(parts, '"xp":' .. data.xp)
    table.insert(parts, '"level":' .. data.level)
    table.insert(parts, '"throughput":' .. data.throughput)
    table.insert(parts, '"conformity":' .. data.conformity)
    table.insert(parts, '"locale":"' .. data.locale .. '"')

    local def_parts = {}
    for _, d in ipairs(data.defeated) do
        table.insert(def_parts, '"' .. d .. '"')
    end
    table.insert(parts, '"defeated":[' .. table.concat(def_parts, ",") .. ']')

    local json = '{' .. table.concat(parts, ",") .. '}'
    window.localStorage:setItem("elefante_save", json)
    window.console:log("[Save] State saved")
end

function Game:load_state()
    local raw = window.localStorage:getItem("elefante_save")
    if raw == nil or raw == js.null then return end

    -- Basic JSON parse via JS
    local data = window.JSON:parse(raw)
    if data == nil or data == js.null then return end

    self.player.hp = tonumber(data.hp) or 100
    self.player.max_hp = tonumber(data.max_hp) or 100
    self.player.xp = tonumber(data.xp) or 0
    self.player.level = tonumber(data.level) or 1
    self.player.throughput = tonumber(data.throughput) or 10
    self.player.conformity = tonumber(data.conformity) or 5

    if data.locale then
        self.locale = tostring(data.locale)
    end

    -- Load defeated villains
    if data.defeated then
        local len = data.defeated.length
        if len then
            for i = 0, len - 1 do
                local v = tostring(data.defeated[i])
                self.defeated_villains[v] = true
            end
        end
    end

    window.console:log("[Load] State loaded — Level " .. self.player.level)
end

-- ============================================================
-- EVENT SETUP
-- ============================================================
function Game:setup_ui()
    -- Main Menu buttons
    document:getElementById("btn-new-game"):addEventListener("click", function()
        self:init_player()
        self.defeated_villains = {}
        window.localStorage:removeItem("elefante_save")
        self:change_state(GameState.VILLAIN_SELECT)
    end)

    document:getElementById("btn-continue"):addEventListener("click", function()
        self:change_state(GameState.VILLAIN_SELECT)
    end)

    document:getElementById("btn-settings"):addEventListener("click", function()
        self:change_state(GameState.SETTINGS)
    end)

    document:getElementById("btn-about"):addEventListener("click", function()
        self:change_state(GameState.ABOUT)
    end)

    -- Settings
    document:getElementById("btn-close-settings"):addEventListener("click", function()
        self:change_state(GameState.MENU)
    end)

    document:getElementById("crt-toggle"):addEventListener("change", function()
        local checked = document:getElementById("crt-toggle").checked
        local overlay = document:getElementById("crt-overlay")
        if checked then
            overlay.classList:remove("disabled")
        else
            overlay.classList:add("disabled")
        end
    end)

    document:getElementById("lang-select"):addEventListener("change", function()
        self.locale = tostring(document:getElementById("lang-select").value)
        window.console:log("[i18n] Language: " .. self.locale)
    end)

    -- About
    document:getElementById("btn-close-about"):addEventListener("click", function()
        self:change_state(GameState.MENU)
    end)

    -- Villain select back
    document:getElementById("btn-back-menu"):addEventListener("click", function()
        self:change_state(GameState.MENU)
    end)

    -- Inventory
    document:getElementById("btn-close-inventory"):addEventListener("click", function()
        if self.current_enemy then
            self:change_state(GameState.BATTLE)
        else
            self:change_state(GameState.VILLAIN_SELECT)
        end
    end)

    -- Action bar
    document:getElementById("btn-attack"):addEventListener("click", function()
        self:player_attack()
    end)

    document:getElementById("btn-defend"):addEventListener("click", function()
        self.player.status = "DEFENDING"
        self.player.status_turns = 1
        self:update_hud()
        self:show_floating_text("🛡️ DEFEND", "heal", 200, 200)
        self.battle_phase = "enemy"
        self:enemy_turn()
    end)

    document:getElementById("btn-item"):addEventListener("click", function()
        self:change_state(GameState.INVENTORY)
    end)

    document:getElementById("btn-analyze"):addEventListener("click", function()
        if self.current_enemy then
            local hint = "Fraqueza: " .. (self.current_enemy.weakness or "???")
            self:show_floating_text("🔍 " .. hint, "heal", 300, 200)
        end
    end)
end

-- ============================================================
-- CANVAS RENDERING
-- ============================================================
function Game:draw()
    local ctx = self.ctx
    local w = self.canvas.width
    local h = self.canvas.height

    -- Clear
    ctx.fillStyle = "#0a0e14"
    ctx:fillRect(0, 0, w, h)

    -- Draw starfield (the Moon's surface)
    math.randomseed(42) -- deterministic stars
    ctx.fillStyle = "rgba(0, 255, 136, 0.15)"
    for i = 1, 60 do
        local sx = math.random(0, w)
        local sy = math.random(0, h)
        local sr = math.random(1, 3)
        ctx:fillRect(sx, sy, sr, sr)
    end
    math.randomseed(os.clock() * 1000)

    -- Draw the Moon (background circle)
    ctx:beginPath()
    ctx:arc(w/2, h/2 + 40, 180, 0, math.pi * 2)
    ctx.fillStyle = "rgba(0, 255, 136, 0.03)"
    ctx.strokeStyle = "rgba(0, 255, 136, 0.1)"
    ctx.lineWidth = 1
    ctx:fill()
    ctx:stroke()

    if self.state == GameState.BATTLE and self.current_enemy then
        self:draw_battle_scene(ctx, w, h)
    else
        self:draw_elephant(ctx, w/2 - 40, h/2 - 40, 80, 80)
    end
end

function Game:draw_elephant(ctx, x, y, w, h)
    -- Body
    ctx.fillStyle = "#4a90d9"
    ctx:fillRect(x, y, w, h)

    -- Eyes
    ctx.fillStyle = "#ffffff"
    ctx:fillRect(x + 15, y + 15, 10, 10)
    ctx:fillRect(x + w - 25, y + 15, 10, 10)
    ctx.fillStyle = "#0a0e14"
    ctx:fillRect(x + 18, y + 18, 4, 4)
    ctx:fillRect(x + w - 22, y + 18, 4, 4)

    -- Trunk
    ctx.fillStyle = "#3a7bc8"
    ctx:fillRect(x + w/2 - 8, y + h - 5, 16, 20)
    ctx:fillRect(x + w/2 - 12, y + h + 12, 8, 8)

    -- Ears
    ctx.fillStyle = "#5aa0e9"
    ctx:fillRect(x - 10, y + 5, 15, 30)
    ctx:fillRect(x + w - 5, y + 5, 15, 30)

    -- Label
    ctx.fillStyle = "#00ff88"
    ctx.font = "10px 'Press Start 2P', monospace"
    ctx.textAlign = "center"
    ctx:fillText("🐘", x + w/2, y - 10)
end

function Game:draw_battle_scene(ctx, w, h)
    -- Player (left side)
    self:draw_elephant(ctx, 120, h/2 - 40, 80, 80)

    -- Enemy (right side)
    local enemy = self.current_enemy
    local ex = w - 200
    local ey = h/2 - 50

    -- Enemy sprite (simple colored rectangle with emoji-like appearance)
    local colors = {
        bloat="#44cc44", deadlock="#cc8844", checkpoint="#ffcc00",
        swarm="#cc44cc", wraparound="#8844cc", corruption="#ff2244"
    }
    ctx.fillStyle = colors[enemy.id] or "#ff0000"

    if enemy.id == "corruption" then
        -- Glitch effect
        local offset_x = math.random(-3, 3)
        local offset_y = math.random(-3, 3)
        ctx:fillRect(ex + offset_x, ey + offset_y, 100, 100)
        ctx.fillStyle = "rgba(255,0,0,0.3)"
        ctx:fillRect(ex + offset_x + 5, ey + offset_y + 5, 100, 100)
    else
        ctx:fillRect(ex, ey, 100, 100)
    end

    -- Enemy face
    ctx.fillStyle = "#ffffff"
    ctx:fillRect(ex + 20, ey + 25, 15, 15)
    ctx:fillRect(ex + 65, ey + 25, 15, 15)
    ctx.fillStyle = "#000000"
    ctx:fillRect(ex + 25, ey + 30, 6, 6)
    ctx:fillRect(ex + 70, ey + 30, 6, 6)

    -- Enemy mouth
    ctx.fillStyle = "#000000"
    ctx:fillRect(ex + 30, ey + 60, 40, 8)

    -- VS text
    ctx.fillStyle = "rgba(255, 255, 255, 0.2)"
    ctx.font = "24px 'Press Start 2P', monospace"
    ctx.textAlign = "center"
    ctx:fillText("VS", w/2, h/2)
end

-- ============================================================
-- GAME LOOP
-- ============================================================
function Game:start_loop()
    local function frame()
        self.frame_count = self.frame_count + 1
        self:draw()
        window:requestAnimationFrame(frame)
    end
    window:requestAnimationFrame(frame)
end

-- ============================================================
-- BOOTSTRAP
-- ============================================================
local game = Game:new()

-- Wait for DOM ready
window:addEventListener("DOMContentLoaded", function()
    game:init()
end)

-- If DOM already loaded (Fengari sometimes runs after DOMContentLoaded)
if document.readyState == "complete" or document.readyState == "interactive" then
    game:init()
end
