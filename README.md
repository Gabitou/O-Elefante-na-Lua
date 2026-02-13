# 🐘 O Elefante na Lua

**Um jogo educativo de RPG de turnos que ensina administração de PostgreSQL através de combate verbal.**

Proteja a Lua (o servidor) das anomalias técnicas — Bloat, Deadlocks, Checkpoints, Connection Swarm, XID Wraparound e Data Corruption — usando seu conhecimento de DBA!

## 🎮 Screenshots

> *Em breve*

## ⚡ Como Jogar

### Windows
1. Baixe o `.zip` da [página de releases](https://github.com/Gabitou/O-Elefante-Na-Lua/releases)
2. Extraia o conteúdo
3. Execute `OElefanteNaLua.exe`
4. O jogo abre automaticamente no navegador

### Linux (Universal)
1. Baixe o arquivo `OElefanteNaLua-1.0.0-linux-amd64.zip`
2. Extraia o conteúdo:
   ```bash
   unzip OElefanteNaLua-1.0.0-linux-amd64.zip
   cd OElefanteNaLua-Linux
   chmod +x OElefanteNaLua
   ./OElefanteNaLua
   ```
   *Nota: O jogo abrirá automaticamente no seu navegador padrão.*

### Rodar do código-fonte
Requer [Go](https://go.dev/dl/) instalado:
```bash
cd server
go run main.go
```

## 🏗️ Arquitetura

| Componente | Tecnologia |
|------------|-----------|
| Lógica do jogo | Lua 5.3 (via [Fengari](https://fengari.io/)) |
| Interface | HTML5 + CSS3 |
| Servidor local | Go |
| Persistência | localStorage |
| i18n | pt-BR, en-US |

O jogo roda inteiramente no navegador. O executável Go serve apenas como servidor local de arquivos estáticos e abre o navegador automaticamente.

## 🎯 Vilões (Anomalias)

| Vilão | Anomalia | Mecânica |
|-------|----------|----------|
| 🟢 O Inchado | Table Bloat / MVCC | HP cresce a cada turno |
| 🔗 O Travador | Deadlocks | Bloqueia opções de resposta |
| ⚡ O Pico | Checkpoint Spikes | Dano massivo a cada 4 turnos |
| 🐝 A Enxurrada | Connection Saturation | Duplica a cada turno |
| 👻 O Espectro | XID Wraparound | Countdown para shutdown |
| 💀 A Corrupção | Data Corruption | Corrompe itens do inventário |

## 📦 Build

### Windows (PowerShell)
```powershell
.\build.ps1 -Target all
```

### Linux/macOS (Make)
```bash
make package-all
```

## 📄 Licença

MIT

## 👤 Autor

**Gabo**
