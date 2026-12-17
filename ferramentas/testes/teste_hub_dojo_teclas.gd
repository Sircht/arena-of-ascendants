extends SceneTree
## Hub e Dojo: regra modular, Enter inerte, engrenagem separada,
## sair da conta com confirmação e teclas do Dojo travadas.
## Rode com: godot --headless --path . -s res://ferramentas/testes/teste_hub_dojo_teclas.gd

const NAV := preload("res://nucleo/navegacao_hub.gd")
const UIH := preload("res://interface/ui_hub.gd")


func _init() -> void:
	var falhas: Array[String] = []
	var main := FileAccess.get_file_as_string("res://main.gd")
	var hub := FileAccess.get_file_as_string("res://interface/ui_hub.gd")
	var pausa := FileAccess.get_file_as_string("res://interface/ui_pause.gd")
	var cidade := FileAccess.get_file_as_string("res://interface/ui_city.gd")
	var gr := UIH.gear_rect()
	var lr := UIH.logout_rect()
	if gr.size != Vector2(28, 28): falhas.append("engrenagem não é a discreta de 28x28")
	if gr.intersects(lr) or lr.position.x - gr.end.x < 16.0: falhas.append("engrenagem colada ao sair da conta")
	if gr.intersects(UIH.perfil_rect()): falhas.append("engrenagem colada ao perfil")
	if main.contains("Rect2(812, 56, 42, 32)") or hub.contains("Rect2(812, 56, 42, 32)"): falhas.append("engrenagem gigante voltou")
	if not hub.contains("pedir_sair_da_conta()"): falhas.append("sair da conta sem confirmação modular")
	if pausa.contains("KEY_ENTER"): falhas.append("Enter ainda aciona o menu")
	if cidade.contains("KEY_ENTER"): falhas.append("Enter ainda abre chat na cidade")
	if not main.contains("code == KEY_H"): falhas.append("Dojo sem trava de teclas")
	if main.contains("training_key(KEY_Y)") or main.contains("training_key(KEY_0)"): falhas.append("atalho escondido do Dojo")
	if main.contains("not dojo_cursor_livre and not card_open"): falhas.append("cursor livre do Dojo ainda trava Q/E/R/Shift")
	if not main.contains("clique é do menu do Dojo, teclado segue lutando"): falhas.append("clique do menu do Dojo ainda dispara ataque básico")
	if not main.contains("dojo_cursor_livre = false") or not main.contains("tr_nocd = true"): falhas.append("Dojo não nasce com skills liberadas e sem recarga")
	if not pausa.contains('out.append(["dojo", "Dojo"])'): falhas.append("ESC sem aba Dojo dentro do Dojo")
	if not pausa.contains('g.mode == "treino" and g.state == "play"'): falhas.append("aba Dojo vazou para fora do Dojo")
	if main.contains("RESETAR SKILLS (0)"): falhas.append("reset duplicado voltou para a direita do Dojo")
	var nav = NAV.new()
	if nav.retrato()["abas_visiveis"] != ["jogar", "herois", "missoes", "colecao", "loja"]:
		falhas.append("abas visíveis do hub mudaram")
	if not nav.selecionar_destino("herois") or nav.aba_atual() != "herois":
		falhas.append("destino herois recusado")
	if nav.selecionar_destino("personagens"):
		falhas.append("id personagens não é o id interno do hub")
	if nav.ao_clicar_engrenagem(false) != NAV.ACAO_ABRIR_CONFIGURACOES or nav.aba_atual() != "herois":
		falhas.append("engrenagem trocou a aba ou não abriu configurações")
	if nav.ao_clicar_engrenagem(true) != NAV.ACAO_NENHUMA:
		falhas.append("engrenagem reabriu configurações já abertas")
	if nav.ao_teclar("enter") != NAV.ACAO_NENHUMA or not nav.tecla_bloqueada("enter"):
		falhas.append("Enter não está inerte no hub")
	if nav.ao_teclar("kp_enter") != NAV.ACAO_NENHUMA or not nav.tecla_bloqueada("kp_enter"):
		falhas.append("Enter do numérico não está inerte no hub")
	if nav.pedir_sair_da_conta() != NAV.ACAO_CONFIRMAR_SAIDA:
		falhas.append("pedir sair não abriu confirmação")
	if nav.selecionar_destino("loja") or nav.ao_clicar_engrenagem(false) != NAV.ACAO_NENHUMA:
		falhas.append("confirmação de saída não é modal")
	if nav.ao_teclar("enter") != NAV.ACAO_NENHUMA or not nav.confirmacao_saida_aberta():
		falhas.append("Enter confirmou ou fechou a saída")
	if nav.ao_clicar_confirmacao("fora") != NAV.ACAO_NENHUMA or not nav.confirmacao_saida_aberta():
		falhas.append("clique fora fechou a confirmação")
	if nav.ao_teclar("esc") != NAV.ACAO_CANCELAR_SAIDA or nav.confirmacao_saida_aberta():
		falhas.append("ESC não cancelou a confirmação")
	if nav.ao_clicar_confirmacao("confirmar") != NAV.ACAO_NENHUMA:
		falhas.append("confirmar sem pedir saiu da conta")
	nav.pedir_sair_da_conta()
	if nav.ao_clicar_confirmacao("confirmar") != NAV.ACAO_SAIR_DA_CONTA:
		falhas.append("clique confirmar não saiu da conta")
	if falhas.is_empty():
		print("TESTE HUB DOJO TECLAS OK")
		quit(0)
	else:
		for f in falhas: push_error(f)
		quit(1)
