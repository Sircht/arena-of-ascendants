# Claude Code

As regras do projeto estão em `AGENTS.md` (valem para qualquer IA). Leia esse arquivo e o `ARCHITECTURE.md` antes de mudar o código.

@AGENTS.md

Para tarefas grandes, use os subagentes de `.claude/agents/` (game-architect coordena; cada especialista só mexe na sua pasta). Ao terminar, rode `godot --headless --path . -s res://ferramentas/testar.gd` e só considere pronto com **TUDO OK**.
