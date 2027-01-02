extends SceneTree
# Teste automático: confere se todos os scripts carregam, se o balance.json está certo
# e roda partidas rápidas bot x bot (1x1 com todos os confrontos e algumas 3x3) procurando erros.
# Rode com ferramentas\testar.bat. No fim mostra "TUDO OK" ou a lista de problemas.

const STEP := 1.0 / 30.0
const KNOWN := ["nome", "pose_dur", "aceleracao_s", "parada_s", "cura", "furia", "dano_extra", "reducao_dano", "velocidade_extra", "alcance_transformado", "ataque_mais_rapido", "desc", "recarga", "dash_controle", "recarga_final", "dano", "dano_final", "dano_carregado", "raio", "raio_final",
	"raio_carregado", "arco", "arco_final", "empurrao", "empurrao_final", "avanco", "atraso", "atordoa", "armadura",
	"duracao_max", "janela_parry", "dano_bloqueado", "atordoa_parry", "alcance", "velocidade", "velocidade_carregado",
	"duracao", "carga_max", "carga_completa_frac", "carga_buffer_s", "alcance_carregado", "perfura", "quica", "salta", "quantidade", "espalhamento", "teleguiado", "aceleracao",
	"frio", "lentidao", "bonus_distancia", "prende", "raio_gatilho", "armar", "tick", "tiro", "blocos", "vida_bloco", "palma_atraso", "emergir_intervalo",
	"distancia", "forca_puxao", "janela", "puxao", "dano_final", "atordoa_final", "indicador", "em_si", "cargas",
	"trava_movimento_s", "velocidade_atirando", "luz_cura", "luz_aliado", "luz_sozinha", "luz_alcance", "escudo_sozinha", "sobra_vira_cura", "dano_brasa", "raio_brasa", "dashes", "tempo_dash", "batidas",
	"dano_costas", "sombra_max", "sombra_dur", "dano_sombra", "executa", "invis_duracao", "bloqueia_projeteis", "deslocamento",
	"marca_intervalo", "marca_duracao", "marca_alcance", "areia_max", "areia_recarga", "sequencia_janela", "dano_onda",
	"lentidao_onda", "raio_onda", "dano_segundo", "dano_volta", "pausa_recarga", "dano_tick_ponteiro", "bonus_recarga_aliado", "raio_ampliado",
	"duracao_ampliada", "dano_por_segundo", "canalizacao", "multiplicador_ampliado", "lentidao_aliado",
	"desc_longe", "desc_perto", "duracao_ponteiro", "janela_ponteiro",
	"recarga_ponteiro", "reducao_percentual_ult_fora_dojo", "reducao_maxima_ult_fora_dojo", "dano_ponteiro", "raio_ponteiro", "alcance_ponteiro", "velocidade_tecelao", "velocidade_ponteiro",
	"bot_distancia_ponteiro", "bot_distancia_tecelao", "bot_espera_troca", "bot_alvo_fraco", "bot_vida_volta_tecelao", "bot_distancia_volta_vida_baixa",
	"combo_bonus_ponteiro", "combo_max_ponteiro", "combo_janela_ponteiro",
	"dano_volta_ponteiro", "empurrao_ponteiro", "lentidao_ponteiro", "recarga_erro_ponteiro", "marca_duracao_ponteiro", "distancia_teleporte_ponteiro",
	"canalizacao_ponteiro", "quantidade_lancas_ponteiro", "dano_lanca_ponteiro", "raio_lanca_ponteiro", "lentidao_lanca_ponteiro",
	"placas_max", "placas_tempo", "placas_reducao", "atraso_final", "avanco_final", "raio_bloco", "espacamento", "velocidade_inicial", "velocidade_maxima", "giro_inicial_graus", "giro_final_graus", "giro_final_porcentagem", "dano_maximo", "raio_impacto", "atordoa_maximo", "controle_mouse", "tempo_aceleracao", "reboque_distancia_frente", "reboque_distancia_maxima", "reboque_dano_parede", "reboque_dano_parede_extra", "reboque_atordoa_parede", "reboque_atordoa_parede_extra", "knockup_raio_extra", "knockup_duracao",
	"recarga_entre", "raio_rastro", "duracao_rastro", "intervalo_rastro", "velocidade_bonus", "duracao_bonus", "escudo", "escudo_duracao", "velocidades", "px_por_metro", "mapa_lado_m", "round_s", "travessia_min_s", "travessia_max_s", "dash_comum_min_m", "dash_comum_max_m", "dash_preciso", "projetil_basico_tempo_min_s", "projetil_basico_tempo_max_s", "tipo_dano", "escala_forca", "escala_magia", "escala_cura", "penetracao_pct", "parte_verdadeira",
	"andar_conjurando", "cooldown_congelar_mesmo_alvo_s", "parar_para_castar", "tempo_parado_castando_s", "ritmo_max", "ritmo_bonus", "ritmo_janela",
	"petala", "petala_aliado", "petala_lanterna", "chama_recarga", "chama_escudo", "chama_duracao", "chama_corrida", "chama_cura_extra", "cura_aliado", "lentidao_forca", "recarga_quebra", "recarga_salvar", "alcance_elo", "alcance_quebra", "raio_mira", "divide_aliado", "divide_paga", "divide_lanterna", "vida_lanterna", "custo_salvar", "andar_no_jardim", "dano_abre", "cura_final", "recarga_puxar", "puxa_folga", "piso_vida", "puxa_velocidade", "puxa_escudo", "ult_por_protecao", "andar_guardando", "guarda_duracao", "alcance_aliado",
	"invulneravel", "bonus_pilar", "teto_bonus_pilar", "dano_tick", "intervalo_tick",
	"estica", "acaba_sozinho", "cura_max", "cura_sozinho", "ult_por_cura", "acumulo_cheio", "dano_final_min",
	"duracao_lamina", "limite", "alcance_curva", "impulso_curva", "raio_estouro", "dano_batida", "atordoa_batida", "max_por_alvo", "curva_graus", "raio_area", "suspende", "distancia_sem_lamina",
	"segura", "arremesso", "anel", "anel_final", "dano_anel", "alcance_foge", "devolve_erro", "brasa_raio", "brasa_duracao", "brasa_tique", "voo_lamina", "velocidade_voo",
	"aliados_max", "cura_minima", "cura_minima_outros", "canos", "carga", "corta_cura", "corta_dano", "cura_extra", "cura_outros", "cura_sozinha", "recarga_canos", "recarga_parada", "velocidade_carregando", "giro_graus_s", "voo",
	"bonus_dobra", "alcance_dobra", "curva_dobra", "prende", "pulsos", "dano_final", "escala_final", "lentidao_forca", "atordoa", "largura_minima", "viagem", "intervalo",
	"energia", "energia_minima", "custo", "gasto", "raio_centro", "dano_borda", "carga_max", "canalizacao", "entrada", "saida", "andar_trocando", "bonus_segundo", "bonus_max", "lentidao_s", "espacamento", "largura"]

# números da dificuldade dos bots em balance.json -> "bots" (veja nucleo/bot.gd)
const ZONA_KEYS := ["centro_m", "raio_inicial_m", "raio_inicial_fracao_diagonal", "duracao_total", "tempo_maximo_round", "fases", "aviso_antes", "pulso_fase_antes", "tolerancia_primeira_exposicao", "tick_dano", "morte_subita_dano_inicial", "morte_subita_aumento_por_segundo", "morte_subita_dano_maximo", "bot_margem_m", "bot_antecipacao_segundos", "bot_decisao_segundos", "terreno_escurecer", "terreno_dessaturar", "terreno_tingir_violeta", "superficie_forca", "anel_glow", "overlay_cor", "anel_nucleo_m", "anel_faixa_m", "parede_altura_m", "parede_opacidade_media", "parede_opacidade_maxima", "bloom_intensidade", "anel_halo_m", "borda_relevo_m", "borda_relevo_forca", "faiscas_quantidade"]
const BOT_KEYS := ["reacao", "erro_mira", "previsao", "desvio", "uso_skill", "ult_espera", "cadencia", "pocao_vida", "carta_aleatoria", "dividir_alvos", "recuo", "passeio_frac", "esquiva_andando", "vida_recuo", "recuo_segundos", "recuo_espera", "busca_buff"]

var problems: Array = []
var errors := 0
var sim
var started := false


class ErrCounter extends Logger:
	var owner_ref
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, script_backtrace: Array) -> void:
		if owner_ref == null or error_type == 1:
			return
		owner_ref.errors += 1
		var where := "%s:%d (%s)" % [file, line, function]
		for bt in script_backtrace:
			if bt is ScriptBacktrace and bt.get_frame_count() > 0:
				where = "%s:%d (%s)" % [bt.get_frame_file(0), bt.get_frame_line(0), bt.get_frame_function(0)]
				break
		var msg := rationale if rationale != "" else code
		if owner_ref.problems.size() < 40:
			owner_ref.problems.append("Erro em execução: %s  em %s" % [msg, where])


func _initialize() -> void:
	var lg := ErrCounter.new()
	lg.owner_ref = self
	OS.add_logger(lg)
	print("1/3 Carregando scripts...")
	check_scripts("res://")
	print("2/3 Conferindo data/balance.json e data/arena.json...")
	check_balance()
	check_arena()
	sim = load("res://main.gd").new()
	sim.headless = true
	sim.auto_play = true
	sim.acc_name = "Teste"
	root.add_child(sim)


func _process(_dt: float) -> bool:
	if started:
		return true
	started = true
	sim.set_process(false)
	print("3/3 Partidas de teste...")
	smoke()
	check_pocao_buffs()
	check_market()
	problems.append_array(load("res://ferramentas/testes/teste_rostos.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_cartas.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_amigos_admin_balance.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_altura_placa.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_barra_vida.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_barra_quebravel.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_brom_forma.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_atlas_modelo.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_atlas_efeitos.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_valeron_modelo.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_nocthar.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_cartas_absurdas.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_reroll_cartas.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_combate.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_aurelia.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_dojo_aliados.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_passivas_aprovadas.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_respawn_passivas.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_peso_golpe.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_combo_tela.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_projeteis.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_boreas_basico.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_boreas_ult.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_boreas_muralha.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_skills_formulas.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_conta_skill.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_rede.gd").rodar())
	problems.append_array(load("res://ferramentas/testes/teste_sessao_login.gd").rodar())
	problems.append_array(load("res://ferramentas/testes/teste_controles.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_foco_janela.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_movimento.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_velocidades.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_previsao.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_previsao_bot.gd").rodar())
	problems.append_array(load("res://ferramentas/testes/teste_login.gd").rodar())
	problems.append_array(load("res://ferramentas/testes/teste_supabase.gd").rodar())
	problems.append_array(load("res://ferramentas/testes/teste_tela_login.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_bots.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_bots_decisoes.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_bot_cerebro.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_bot_desvio.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_entrada_ascensao.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_atlas_animacao.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_movimento_mapa_vitoria.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_skins_atlas.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_pecas_atlas.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_valeron_alpha.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_skins_rede.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_vesper_arlequim.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_solenne_fenix.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_boreas_espectral.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_tekton_circo.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_mori_circo.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_vorana_circo.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_aurelia_lunar.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_correio.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_loading_partida.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_moita.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_espectador.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_admin_crase.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_idioma.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_visual_3d.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_brom_daiken_aura.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_kaykit_herois.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_ue_fonte.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_magnus_v5.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_colecao.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_camera_fog.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_nevoa_rapida.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_interface_leve.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_camada_hud.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_medidor_quadro.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_quadro_leve.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_faiscas_nativas.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_contas_nativas.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_movimentacao.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_zona_circular.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_mapa_fundido.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_cartas_arte.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_cartas_texto.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_esqueleto_debug.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_vfx_piloto.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_efeitos_skill.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_chao_vivo.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_vesper_animacao.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_lyra_aion_animacao.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_ancoragem_dash.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_chat.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_menu_esc.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_vorana.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_gravion.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_anthares.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_solenne.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_tekton.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_sirius.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_pele_sirius.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_mori.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_boreas.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_mapa_cache.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_mapa_kit.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_passada.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_audio.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_narracao_helmy.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_vfx_skills.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_menu_arte_chat.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_rework_personagens.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_mapa_modular.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_fluxo_mapa.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_varredura_mapa.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_altura_mapa.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_minimapa.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_fresta_cenario.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_travessia_60_bots.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_pos_partida.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_pontos_partida.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_runas.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_zona_sorteada.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_buffs_3d.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_dash_preciso.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_meteoro_3d.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_bau_3d.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_bau_loot.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_selecao_versus_fim.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_sala_personalizada.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_aion.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_atlas.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_faccoes.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_artes_padronizadas.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_avisos.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_marca_vesper.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_icones_hud.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_cursor_mira.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_status_personagem.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_notas_skill.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_rugido.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_cores_leitura.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_lyra_feedback.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_selecao_padronizada.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_seletor_pocao.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_selecao_grade_scroll.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_hub_lobby.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_hub_abas.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_codigos.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_loja_gold.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_guild.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_aion_hud_melee.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_itens_adm.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_selo_arcano.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_musica_epica.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_configuracoes.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_chat_captura.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_observador_adm.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_dojo.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_dojo_simulador.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_recarga_buff.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_decal_range.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_clique_basico.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_mira_segurar.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_em_si.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_simbolos_svg.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_icones_skill_svg.gd").rodar(sim))
	problems.append_array(load("res://ferramentas/testes/teste_icones_pintados.gd").rodar(sim))
	print("")
	if problems.is_empty():
		print("==============================")
		print("  TUDO OK  (nenhum erro encontrado)")
		print("==============================")
		quit(0)
	else:
		print("==============================")
		print("  %d PROBLEMA(S):" % problems.size())
		for p in problems:
			print("  - " + p)
		print("==============================")
		quit(1)
	return true


func check_scripts(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			var path := dir.path_join(f)
			var sc = load(path)
			if sc == null or not sc.can_instantiate():
				problems.append("Script com erro de sintaxe: " + path)
	for sub in d.get_directories():
		if sub.begins_with(".") or sub in ["addons", "test"]:
			continue
		# pasta com .gdignore não faz parte do jogo (ex.: launcher/, que é outro projeto Godot)
		if FileAccess.file_exists(dir.path_join(sub).path_join(".gdignore")):
			continue
		check_scripts(dir.path_join(sub))


func check_balance() -> void:
	var path := "res://data/balance.json"
	if not FileAccess.file_exists(path):
		problems.append("Falta o arquivo data/balance.json")
		return
	var js := JSON.new()
	if js.parse(FileAccess.get_file_as_string(path)) != OK:
		problems.append("balance.json: erro na linha %d (%s). Dica: vírgula sobrando ou faltando, aspas, ou número com vírgula em vez de ponto." % [js.get_error_line(), js.get_error_message()])
		return
	var data: Dictionary = js.data
	for c in data:
		if c in ["geral", "zona", "pocao", "buffs", "bots", "ataque_andando", "rodada"] or c.begins_with("_"):
			continue
		var h: Dictionary = data[c]
		for k in ["vida", "velocidade", "skills"]:
			if not h.has(k):
				problems.append("balance.json: herói '%s' sem o campo '%s'" % [c, k])
		for k in ["b", "q", "e", "r", "s"]:
			if not h.get("skills", {}).has(k):
				problems.append("balance.json: herói '%s' sem a skill '%s'" % [c, k])
		for sk in h.get("skills", {}):
			check_skill_keys("%s.%s" % [c, sk], h["skills"][sk])
	# ZoneManager: todos os parâmetros configuráveis precisam existir e ser conhecidos
	var zona: Dictionary = data.get("zona", {})
	if zona.is_empty():
		problems.append("balance.json: falta o bloco zona do ZoneManager")
	for k in ZONA_KEYS:
		if not zona.has(k):
			problems.append("balance.json: zona sem o parâmetro '%s'" % k)
	for k in zona:
		if not k in ZONA_KEYS and not str(k).begins_with("_"):
			problems.append("balance.json: zona.%s não é usado pelo ZoneManager (erro de digitação?)" % k)
	# respawn gradual (debuff de cargas): numeros modulares no geral, teto de 15s
	var geral: Dictionary = data.get("geral", {})
	for k in ["tempo_renascer_acrescimo_por_carga", "tempo_renascer_maximo", "tempo_renascer_janela_cargas"]:
		if not (geral.get(k) is float or geral.get(k) is int) or float(geral.get(k, 0.0)) <= 0.0:
			problems.append("balance.json: geral.%s deve ser numero positivo" % k)
	if float(geral.get("tempo_renascer_maximo", 0.0)) != 15.0:
		problems.append("balance.json: teto do respawn gradual deve ser 15s")
	# dificuldade dos bots (nucleo/bot.gd): as três faixas com todos os números
	var bots: Dictionary = data.get("bots", {})
	for nv in ["facil", "normal", "dificil"]:
		if not bots.has(nv):
			problems.append("balance.json: falta bots.%s" % nv)
			continue
		for k in BOT_KEYS:
			if not (bots[nv].get(k) is float or bots[nv].get(k) is int):
				problems.append("balance.json: bots.%s sem o número '%s'" % [nv, k])
		for k in bots[nv]:
			if not k in BOT_KEYS:
				problems.append("balance.json: bots.%s.%s não é usado pelo bot (erro de digitação?)" % [nv, k])


func check_arena() -> void:
	if not FileAccess.file_exists("res://data/arena.json"):
		problems.append("Falta o arquivo data/arena.json")
		return
	var props: Array = []
	var dp := DirAccess.open("res://assets/props/")
	if dp != null:
		for f in dp.get_files():
			var fn: String = f.trim_suffix(".import")
			if fn.to_lower().ends_with(".png"):
				props.append(fn.get_basename())
	var maps := {"arena.json": "res://data/arena.json"}
	var dm := DirAccess.open("res://data/mapas/")
	if dm != null:
		for f in dm.get_files():
			if f.ends_with(".json"):
				maps["mapas/" + f] = "res://data/mapas/" + f
	for name in maps:
		check_map(name, maps[name], props)
	check_cards()


func check_map(name: String, path: String, props: Array) -> void:
	var js := JSON.new()
	if js.parse(FileAccess.get_file_as_string(path)) != OK:
		problems.append("%s: erro na linha %d (%s)" % [name, js.get_error_line(), js.get_error_message()])
		return
	var k: float = float(js.data.get("escala", 1.0))
	var rad := Vector2(800, 266) * k
	# cenário pronto: a área de andar vem do próprio mapa (pixels da imagem x fundo_escala)
	var ar = js.data.get("area", null)
	if ar is Array and ar.size() >= 2 and js.data.has("fundo"):
		rad = Vector2(float(ar[0]), float(ar[1])) * float(js.data.get("fundo_escala", 1.0)) * k
	var spawns := [Vector2(-420, 0), Vector2(420, 0), Vector2(-390, -80), Vector2(-390, 80), Vector2(390, -80), Vector2(390, 80)]
	if name != "arena.json":
		spawns = [] if not js.data.has("fundo") else spawns
		for j in range(10):
			var a := TAU * j / 10.0 + PI
			spawns.append(Vector2(cos(a) * rad.x, sin(a) * rad.y) * 0.62)
	var i := 0
	for o in js.data.get("obstaculos", []):
		i += 1
		var where := "obstáculo %d (%s)" % [i, o.get("tipo", "")]
		var tipo := str(o.get("tipo", ""))
		if not tipo in ["pilar", "bloco", "muro"] and not tipo in props:
			problems.append("%s: %s com tipo '%s' (use pilar, bloco, muro ou o nome de um PNG de assets/props)" % [name, where, tipo])
		for key in ["x", "y", "largura", "profundidade"]:
			if o.has(key) and not (o.get(key) is float or o.get(key) is int):
				problems.append("%s: %s sem número em '%s'" % [name, where, key])
		var c := Vector2(float(o.get("x", 0)), float(o.get("y", 0)))
		var info: Dictionary = load("res://main.gd").PROP_INFO.get(tipo, {})
		# enfeite (não sólido) pode ficar fora da ilha
		if not bool(o.get("solido", info.get("solido", true))):
			continue
		if Vector2(c.x / rad.x, c.y / rad.y).length() > 0.95:
			problems.append("%s: %s está fora da área de andar" % [name, where])
		var r := Rect2(c - Vector2(float(o.get("largura", 40)), float(o.get("profundidade", 30))) * 0.5, Vector2(float(o.get("largura", 40)), float(o.get("profundidade", 30)))).grow(16.0)
		for sp in spawns:
			if r.has_point(sp):
				problems.append("%s: %s está em cima de um ponto de nascimento (%d, %d)" % [name, where, sp.x, sp.y])


func check_cards() -> void:
	var path := "res://data/cartas.json"
	if not FileAccess.file_exists(path):
		problems.append("Falta o arquivo data/cartas.json")
		return
	var js := JSON.new()
	if js.parse(FileAccess.get_file_as_string(path)) != OK:
		problems.append("cartas.json: erro na linha %d (%s)" % [js.get_error_line(), js.get_error_message()])
		return
	# números do modo de cartas ficam no "config" do cartas.json (como o KNOWN do balance.json):
	# campo com nome errado ou esquecido no código aparece aqui. Campo novo: acrescente nesta lista.
	var cfg_ok := ["vida_mult", "segundos_por_rodada", "zona_comeca_em", "zona_final", "zona_dano_por_segundo", "zona_dano_aumento_por_minuto", "segundos_entre_rounds", "pontos_por_abate", "pontos_por_vencer_round", "tempo_renascer", "segundos_para_escolher", "rerolls_por_round", "peso_raridade", "maldita_a_partir_da_rodada", "cartas_para_o_ultimo", "chance_evento", "evento_a_partir_da_rodada", "pontos_por_derrubar_coroa", "segunda_chance_vida", "segunda_chance_invulneravel", "max_nivel_carta", "bots_cacam_coroa", "bots_cacam_rancor", "chance_bau", "bau_aparece_em", "bau_segundos_para_abrir", "bau_raio", "bots_buscam_bau", "meteoro_intervalo", "meteoro_aviso", "meteoro_raio", "meteoro_dano", "peso_carta_repetida", "peso_carta_heroi", "atordoar_duracao", "queimar_duracao", "ferida_duracao", "ferida_maxima", "explosao_raio", "polvora_dano", "polvora_raio", "polvora_atraso", "domino_dano", "domino_raio", "domino_atraso", "domino_queda", "domino_elos", "furia_abaixo_de", "escudo_duracao", "segundos_no_podio"]
	for k in js.data.get("config", {}):
		if not k in cfg_ok:
			problems.append("cartas.json: campo '%s' desconhecido no config (nome errado? se for novo, ponha em check_cards de testar.gd)" % k)
	# efeitos conhecidos = os de "efeitos_info" (cada um tem regra no código: veja nucleo/cartas.gd e combate/combate.gd)
	var ok_fx: Array = js.data.get("efeitos_info", {}).keys()
	for k in ["dano", "vida", "velocidade", "recarga", "recarga_dash", "ult", "roubo_de_vida", "regeneracao", "resistencia",
		"espinhos", "executar", "critico", "cura_ao_abater", "recarga_ao_abater", "projeteis", "quica", "perfura", "alcance",
		"velocidade_projetil", "tamanho_projetil", "cargas_q", "cargas_e", "cargas_s", "cargas_r", "segunda_chance", "atordoar_chance",
		"queimar", "furia", "escudo_por_round", "explosao_ao_morrer", "velocidade_ao_abater", "ult_inicial", "cacador"]:
		if not k in ok_fx:
			problems.append("cartas.json: falta '%s' em efeitos_info (rótulo da carta)" % k)
	var fams: Dictionary = js.data.get("familias", {})
	for fam in fams:
		for n in fams[fam].get("conjuntos", {}):
			if int(n) < 2:
				problems.append("cartas.json: conjunto '%s' com %s carta (precisa de 2 ou mais)" % [fam, n])
			for k in fams[fam]["conjuntos"][n]:
				if not k in ok_fx:
					problems.append("cartas.json: efeito desconhecido '%s' no conjunto '%s'" % [k, fam])
	# combos secretos: cartas que existem e efeitos conhecidos
	var ids_cartas: Array = js.data.get("cartas", []).map(func(c): return str(c.get("id", "")))
	for cb in js.data.get("combos", []):
		if cb.get("cartas", []).size() < 2:
			problems.append("cartas.json: combo '%s' precisa de 2 cartas ou mais" % cb.get("id", ""))
		for id in cb.get("cartas", []):
			if not str(id) in ids_cartas:
				problems.append("cartas.json: combo '%s' usa carta que não existe ('%s')" % [cb.get("id", ""), id])
		for k in cb.get("efeitos", {}):
			if not k in ok_fx:
				problems.append("cartas.json: efeito desconhecido '%s' no combo '%s'" % [k, cb.get("id", "")])
	for e in js.data.get("eventos", []):
		for k in e.get("efeitos", {}):
			if not k in ok_fx or k == "vida":
				problems.append("cartas.json: efeito '%s' não vale em evento ('%s')" % [k, e.get("id", "")])
	var ids := {}
	for c in js.data.get("cartas", []):
		var id := str(c.get("id", ""))
		if id == "" or ids.has(id):
			problems.append("cartas.json: carta sem id ou com id repetido ('%s')" % id)
		ids[id] = true
		if not str(c.get("raridade", "comum")) in ["comum", "rara", "lendaria", "maldita"]:
			problems.append("cartas.json: '%s' com raridade '%s' (use comum, rara, lendaria ou maldita)" % [id, c.get("raridade", "")])
		if not fams.has(str(c.get("familia", ""))):
			problems.append("cartas.json: '%s' com família '%s' que não existe em 'familias'" % [id, c.get("familia", "")])
		for k in c.get("efeitos", {}):
			if not k in ok_fx:
				problems.append("cartas.json: efeito desconhecido '%s' na carta '%s'" % [k, id])
	if ids.size() < 6:
		problems.append("cartas.json: poucas cartas (precisa de pelo menos 6)")


func check_skill_keys(where: String, d: Dictionary) -> void:
	for k in d:
		if not k in KNOWN:
			problems.append("balance.json: campo desconhecido '%s' em %s (erro de digitação?)" % [k, where])
		elif k == "tiro" and d[k] is Dictionary:
			check_skill_keys(where + ".tiro", d[k])
		elif k == "tipo_dano":
			if not d[k] in ["fisico", "magico", "verdadeiro"]:
				problems.append("balance.json: tipo_dano inválido '%s' em %s" % [d[k], where])
		elif k == "controle_mouse":
			if not d[k] is bool:
				problems.append("balance.json: 'controle_mouse' em %s precisa ser true ou false" % where)
		elif k == "tempo_aceleracao":
			# tempo ate a velocidade maxima da corrida (Marcha do Colosso: 2,0 s
			# acelerando dentro dos 3,2 s de duracao, depois segura o embalo)
			if not (d[k] is float or d[k] is int):
				problems.append("balance.json: 'tempo_aceleracao' em %s precisa ser número de segundos" % where)
			elif float(d[k]) < 0.1 or float(d[k]) > float(d.get("duracao", 10.0)):
				problems.append("balance.json: 'tempo_aceleracao' em %s fora da faixa de 0,1 s até a duração da skill (%.2f s)" % [where, float(d.get("duracao", 10.0))])
		elif k == "indicador":
			if not d[k] in ["linha", "area", "em_volta", "cone", "muro", "dash", "nenhum", "alvo"]:
				problems.append("balance.json: indicador '%s' em %s não existe (use linha, area, em_volta, cone, muro, dash, alvo ou nenhum)" % [d[k], where])
		elif not k in ["nome", "desc", "desc_longe", "desc_perto", "tiro"] and not (d[k] is float or d[k] is int):
			problems.append("balance.json: '%s' em %s precisa ser número" % [k, where])
		elif not k in ["nome", "desc", "desc_longe", "desc_perto", "tiro"] and float(d[k]) < 0.0 and k != "aceleracao":
			problems.append("balance.json: '%s' em %s está negativo" % [k, where])


func run(mode: String, a: String, b: String, allies: Array = [], foes: Array = [], seconds: float = 40.0) -> void:
	sim.mode = mode
	sim.my_cls = a
	sim.enemy_cls = b
	sim.ally_cls = allies
	sim.foe_cls = foes if mode == "3x3" else [b]
	sim.score = [0, 0]
	sim.team_kills = [0, 0]
	sim.match_t = 0.0
	sim.start_round()
	for i in range(int(seconds / STEP)):
		sim.tick(STEP)
		if sim.state != "play" and sim.state != "over":
			break


var last3 := [0, 0, 0]

# Sem _process, a tela versus não avança sozinha. Duplas já inicia em play.
func iniciar_caos() -> void:
	sim.begin()
	if sim.state == "vs":
		sim.start_round()
	if sim.state != "play" or sim.P.size() != sim.ffa_n:
		problems.append("Caos não iniciou com %d jogadores" % sim.ffa_n)


func smoke() -> void:
	var order: Array = sim.ORDER
	for a in order:
		for b in order:
			if a != b:
				var before := errors
				run("1x1", a, b)
				if errors > before:
					problems.append("Erros durante 1x1 %s x %s" % [a, b])
	for k in range(4):
		var p: Array = order.duplicate()
		p.shuffle()
		run("3x3", p[0], p[1 % p.size()], [p[1 % p.size()], p[2 % p.size()]], [p[3 % p.size()], p[0], p[1 % p.size()]], 300.0)
		last3 = [sim.score[0], sim.score[1], sim.rodada]
	# todos contra todos com 10 jogadores, cartas e zona (o "jogador" também é bot)
	for k in range(2):
		var before := errors
		sim.mode = "ffa"
		sim.ffa_n = 10
		sim.my_cls = order[k % order.size()]
		sim.foe_cls = []
		sim.auto_play = true
		iniciar_caos()
		sim.P[0].bot = true
		if sim.card_open:
			sim.choose_card(0)
			sim.card_open = false
		for i in range(int(420.0 / STEP)):
			sim.tick(STEP)
			if sim.card_open:
				sim.choose_card(randi() % sim.card_opts.size())
				sim.card_open = false
			if sim.state != "play":
				break
		if errors > before:
			problems.append("Erros durante o todos contra todos")
		var ks: Array = sim.P.map(func(o): return o.kills)
		print("   FFA %d: rodadas %d, estado %s, pontos %s, cartas do 1º: %s" % [k + 1, sim.rodada, sim.state, str(sim.P.map(func(o): return o.pts)), str(sim.P[0].cards)])
	# MODO CAOS em duplas: 2 e 4 duplas; cada dupla tem 2, a rodada só acaba quando sobra uma dupla,
	# e os dois da dupla dividem a colocação
	for n in [4, 8]:
		var before := errors
		sim.mode = "ffa"
		sim.ffa_duplas = true
		sim.ffa_n = n
		sim.my_cls = order[0]
		sim.foe_cls = []
		sim.auto_play = true
		iniciar_caos()
		sim.P[0].bot = true
		if sim.ffa_times() != n / 2:
			problems.append("Duplas %d: esperava %d duplas, veio %d" % [n, n / 2, sim.ffa_times()])
		for t in range(n / 2):
			if sim.P.filter(func(o): return o.team == t).size() != 2:
				problems.append("Duplas %d: o time %d não tem 2 lutadores" % [n, t])
		var fins := 0
		for i in range(int(420.0 / STEP)):
			var antes: float = sim.round_end_t
			sim.tick(STEP)
			if sim.card_open:
				sim.choose_card(randi() % sim.card_opts.size())
				sim.card_open = false
			if antes < 0.0 and sim.round_end_t >= 0.0:
				fins += 1
				# Rodada 120s vence por pontos/meta: pode acabar com varias duplas vivas.
			if sim.state != "play":
				break
		if fins == 0:
			problems.append("Duplas %d: nenhuma rodada terminou" % n)
		if sim.ffa_rank(sim.P[0]) != sim.ffa_rank(sim.P[1]):
			problems.append("Duplas %d: você e seu parceiro ficaram em lugares diferentes" % n)
		if errors > before:
			problems.append("Erros durante o Caos em duplas")
		print("   Caos em duplas (%d): rodadas %d, estado %s, pontos por dupla %s" % [n, sim.rodada, sim.state, str(range(n / 2).map(func(t): return sim.ffa_team_score(t)[0]))])
		sim.ffa_duplas = false
	# mapas com chão pintado na forma livre: todo mundo tem que ficar em cima do chão
	var dm := DirAccess.open("res://data/mapas/")
	if dm != null:
		for f in dm.get_files():
			if not f.ends_with(".json"):
				continue
			var txt := FileAccess.get_file_as_string("res://data/mapas/" + f)
			if not txt.contains("\"livre\"") and not txt.contains("\"fundo\""):
				continue
			var before := errors
			sim.force_map = f.get_basename()
			sim.mode = "ffa"
			sim.ffa_n = 6
			sim.my_cls = order[0]
			sim.foe_cls = []
			sim.auto_play = true
			iniciar_caos()
			sim.P[0].bot = true
			var fora := 0
			var seguidos := {}
			for i in range(int(200.0 / STEP)):
				sim.tick(STEP)
				if sim.card_open:
					sim.choose_card(0)
					sim.card_open = false
				if sim.state != "play":
					break
				# um quadro fora pode acontecer (puxão/teleporte depois do passo do lutador); dois seguidos é erro
				for o in sim.P:
					if o.hp > 0.0 and not sim.CH.walk_ok(sim, o.x, o.y):
						seguidos[o] = seguidos.get(o, 0) + 1
						if seguidos[o] >= 2:
							fora += 1
					else:
						seguidos[o] = 0
			sim.force_map = ""
			if errors > before:
				problems.append("Erros jogando no mapa %s" % f)
			if fora > 0:
				problems.append("Mapa %s: lutador fora do chão %d vezes" % [f, fora])
			print("   %s %s: %d rodadas, ninguém fora do chão: %s" % ["cenário" if txt.contains("\"fundo\"") else "chão livre", f, sim.rodada, str(fora == 0)])
	sim.auto_play = false
	sim.mode = "1x1"
	sim.load_arena("arena")
	# efeitos animados: todo nome usado no código precisa existir em assets/vfx/proprios/ ou assets/vfx/terceiros/
	var fxo = load("res://mundo/fx.gd").new()
	if fxo.USE_THIRD_PARTY:
		for src in ["herois/skills_war.gd", "herois/skills_brom.gd", "herois/skills_mag.gd", "herois/skills_dk.gd", "herois/skills_arc.gd", "main.gd"]:
			var code := FileAccess.get_file_as_string("res://" + src)
			var rx := RegEx.create_from_string("(?:\"nm\": |fx\\.anim\\(|\"vfx\": )\"([a-z_]+)\"")
			for mt in rx.search_all(code):
				var nm := mt.get_string(1)
				if not fxo.has_vfx(nm):
					problems.append("%s usa o efeito '%s', mas ele não existe em assets/vfx/proprios/ nem em assets/vfx/terceiros/" % [src, nm])
	# aba HERÓIS do hub: toda animação da galeria tem que apontar para quadros que existem
	var UIHE = load("res://interface/hub/aba_personagens.gd")
	for c in sim.ORDER:
		for a in ["idle", "run", "hurt", "down", "b", "q", "e", "r", "s"]:
			for nm in UIHE.anim_of(sim, c, a)[0]:
				if not FileAccess.file_exists("res://assets/%s/%s.png" % [c, nm]):
					problems.append("Aba HERÓIS: %s/%s.png não existe (animação %s)" % [c, nm, a])
		sim.gal_cls = c
		UIHE.pick_anim(sim, "auto")
		for i in range(400):
			UIHE.update(sim, 0.05)
			UIHE.current_frame(sim)
	# a tela de seleção e o placar também precisam desenhar sem erro: chama a lógica deles
	sim.state = "menu"
	sim.UIS.update(sim, 0.1)
	sim.go_hub()
	print("   %d confrontos 1x1 e 4 partidas 3x3 rodadas (último placar 3x3: %d x %d, rodadas %d)" % [order.size() * (order.size() - 1), last3[0], last3[1], last3[2]])



# poção (slot F, 1 tipo por partida) e buffs lootáveis no mapa
func check_pocao_buffs() -> void:
	print("   Poção e buffs de mapa...")
	run("1x1", "war", "arc", [], [], 5.0)
	var m = sim.P[0]
	var foe = sim.P[1]
	m.inv = 0.0
	m.blk = false
	m.blk_t = 0.0
	foe.inv = 0.0
	foe.blk = false
	foe.blk_t = 0.0
	# rede: whitelist, CD_KEYS e versão
	if not "p" in sim.net.CD_KEYS:
		problems.append("Poção: 'p' não está em CD_KEYS (rede)")
	problems.append_array(load("res://ferramentas/testes/teste_layout_lan.gd").rodar(sim))
	if str(sim.net.VERSION) != "aoa-lan-36":
		problems.append("Rede: VERSION deveria ser aoa-lan-36 (temporizador da Pocao de Midas)")
	# cura: 20% da vida máx, cooldown 40 s
	m.pocao_tipo = "cura"
	m.hp = m.maxhp * 0.5
	m.cd["p"] = 0.0
	sim.use_pocao(m)
	if absf(m.hp - m.maxhp * 0.70) > 1.0:
		problems.append("Poção de cura não curou 20%% da vida máx (hp=%s)" % str(m.hp))
	if m.cd["p"] < 39.0:
		problems.append("Poção: cooldown não foi para 40 s")
	# segundo uso com cooldown não faz nada
	var hp0: float = m.hp
	sim.use_pocao(m)
	if m.hp != hp0:
		problems.append("Poção foi usada de novo com cooldown ativo")
	# cura com vida cheia: bloqueada, sem consumir nem entrar em cooldown
	m.hp = m.maxhp
	m.cd["p"] = 0.0
	sim.use_pocao(m)
	if m.cd["p"] > 0.0:
		problems.append("Poção de cura com vida cheia entrou em cooldown")
	# escudo: 30% da vida máx, absorve antes da vida
	m.pocao_tipo = "escudo"
	m.hp = m.maxhp * 0.5
	m.inv = 0.0
	m.blk = false
	m.blk_t = 0.0
	sim.use_pocao(m)
	if absf(m.escudo - m.maxhp * 0.30) > 1.0 or not is_equal_approx(m.escudo_t, 3.0):
		problems.append("Poção de escudo não deu 30% da vida máx")
	var hp1: float = m.hp
	sim.dmg(m, 100.0, foe, {"src": "b", "tipo_dano": "verdadeiro", "sem_escala": true})
	if m.hp != hp1:
		problems.append("Escudo não absorveu o dano antes da vida")
	if absf(m.escudo - (m.maxhp * 0.30 - 100.0)) > 1.0:
		problems.append("Escudo não foi consumido pelo dano como esperado (escudo=%s)" % str(m.escudo))
	# Isolar as poções da vida e dos efeitos aleatórios da partida de teste.
	var alvo = sim.make_team_fighter("war", 0, 0)
	alvo.hp = alvo.maxhp
	alvo.na_base = false
	alvo.mx = 1.0
	alvo.sx = 1.0
	var x0: float = alvo.x
	sim.andar(alvo, 0.1)
	var normal: float = alvo.x - x0
	alvo.pocao_tipo = "agilidade"
	sim.use_pocao(alvo)
	x0 = alvo.x
	sim.andar(alvo, 0.1)
	if normal <= 0 or absf(alvo.x - x0 - normal * 1.35) > 0.01 or alvo.cd.p != 25.0 or alvo.agilidade_t != 3.0:
		problems.append("Agilidade: velocidade, duração ou recarga incorreta")
	alvo.agilidade_t = 1.0
	sim.use_pocao(alvo)
	if alvo.agilidade_t != 1.0:
		problems.append("Agilidade renovada durante a recarga")
	alvo.pocao_tipo = "purificacao"
	alvo.cd.p = 0.0
	sim.use_pocao(alvo)
	if alvo.cd.p != 0.0:
		problems.append("Purificação gastou recarga sem controle")
	for campo in ["root", "slow", "frz", "stun"]:
		alvo.set(campo, 1.0)
	sim.queue_press(alvo, "p")
	if alvo.root + alvo.slow + alvo.frz + alvo.stun > 0.0 or alvo.cd.p != 40.0:
		problems.append("Purificação não removeu os controles")
	alvo.pocao_tipo = "inabalavel"
	alvo.cd.p = 0.0
	alvo.imm = 0.0
	sim.use_pocao(alvo)
	sim.cc(alvo, "stun", 1.0, foe)
	sim.lentidao(alvo, 1.0, foe)
	if alvo.stun > 0 or alvo.slow > 0 or alvo.cd.p != 45.0 or alvo.inabalavel_t != 4.0:
		problems.append("Inabalável não preveniu o controle")
	alvo.inabalavel_t = 0.0
	sim.lentidao(alvo, 1.0, foe)
	if alvo.slow <= 0:
		problems.append("Inabalável ainda bloqueia após expirar")
	# buffs: spawn, aplicação e limpeza na morte
	sim.init_buffs()
	if sim.buffs.size() != 3:
		problems.append("Buffs: init não criou 3 pontos")
	sim.aplicar_buff(m, "dano")
	if m.buff_dano_t <= 0.0:
		problems.append("Buff de Fúria não aplicou")
	sim.aplicar_buff(m, "vel")
	if m.buff_vel_t <= 0.0:
		problems.append("Buff de Vento não aplicou")
	sim.aplicar_buff(m, "regen")
	if m.regen_t <= 0.0:
		problems.append("Buff de Regeneração não aplicou")
	# dano com Fúria é maior que sem
	var C = load("res://combate/combate.gd")
	var tgt = sim.P[1]
	tgt.hp = tgt.maxhp
	tgt.inv = 0.0
	tgt.blk = false
	tgt.blk_t = 0.0
	m.buff_dano_t = 0.0
	var sem := float(C.dano(sim, tgt, 100.0, m, {})["aplicado"])
	tgt.hp = tgt.maxhp
	tgt.inv = 0.0
	m.buff_dano_t = 12.0
	var com := float(C.dano(sim, tgt, 100.0, m, {})["aplicado"])
	if com <= sem:
		problems.append("Buff de Fúria não aumentou o dano (%s vs %s)" % [str(com), str(sem)])
	# morrer limpa buffs e escudo
	m.buff_dano_t = 12.0
	m.buff_vel_t = 12.0
	m.regen_t = 10.0
	m.escudo = 100.0
	m.inv = 0.0
	m.blk = false
	m.blk_t = 0.0
	sim.dmg(m, 99999.0, foe, {"src": "b"})
	if m.buff_dano_t > 0.0 or m.buff_vel_t > 0.0 or m.regen_t > 0.0 or m.escudo > 0.0:
		problems.append("Morrer não limpou os buffs/escudo")
	# cooldown da poção persiste entre rodadas
	run("1x1", "war", "arc", [], [], 2.0)
	sim.P[0].cd["p"] = 20.0
	sim.start_round()
	if float(sim.P[0].cd.get("p", 0.0)) < 19.0:
		problems.append("Cooldown da poção não persistiu entre rodadas")
	print("   poção/buffs: ok")


# mercado de jogadores (mercado.gd): ordens, compra/venda na hora, cancelar, oficina e comerciantes BOT.
# Usa um livro temporário e um perfil de mentira, sem mexer nas contas nem no mercado de verdade.
func check_market() -> void:
	print("   Mercado de jogadores...")
	var M = load("res://nucleo/mercado.gd")
	var before := errors
	var old_acc = sim.accounts
	var old_prof = sim.prof
	var old_name = sim.acc_name
	M.file_path = "user://mercado_teste.cfg"
	M.reset_cache()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(M.file_path))
	sim.accounts = null
	sim.acc_name = "Teste"
	sim.prof = {"gold": 1000, "equip": {}}
	if not sim.city.has("log"):
		sim.city["log"] = []
	var fail := func(s: String): problems.append("Mercado: " + s)
	if M.catalog(sim).size() < 10:
		fail.call("catálogo com poucos itens")
	M.tick_bots(sim)
	for id in M.catalog(sim):
		var b: Array = M.best(sim, id)
		if b[0] <= 0 or b[1] <= 0 or b[1] >= b[0]:
			fail.call("BOTs não abriram ordens certas para %s (%s)" % [id, str(b)])
	# comprar agora: paga o preço do livro e recebe o item
	var b0: Array = M.best(sim, "fragmento")
	var r: Array = M.buy_now(sim, "fragmento", 1)
	if r[0] != 1 or r[1] != b0[0] or M.qty(sim, "fragmento") != 1 or int(sim.prof["gold"]) != 1000 - b0[0]:
		fail.call("comprar agora deu errado %s" % str(r))
	# vender agora: recebe a melhor compra menos a taxa
	var g0 := int(sim.prof["gold"])
	var bb: int = M.best(sim, "fragmento")[1]
	r = M.sell_now(sim, "fragmento", 1)
	if r[0] != 1 or int(sim.prof["gold"]) != g0 + int(floor(bb * (1.0 - M.tax_sale()))) or M.qty(sim, "fragmento") != 0:
		fail.call("vender agora deu errado %s" % str(r))
	# ordem de compra abaixo do mercado: guarda o ouro + taxa; cancelar devolve o ouro
	g0 = int(sim.prof["gold"])
	var msg: String = M.place(sim, "compra", "cristal", 5, 2)
	if M.my_orders(sim).size() != 1 or int(sim.prof["gold"]) != g0 - 10 - 1:
		fail.call("ordem de compra: %s" % msg)
	M.cancel(sim, int(M.my_orders(sim)[0]["id"]))
	if M.my_orders(sim).size() != 0 or int(sim.prof["gold"]) != g0 - 1:
		fail.call("cancelar não devolveu o ouro")
	# ordem de venda acima do mercado: o item fica guardado
	M.add_item(sim.prof, "fragmento", 5)
	M.place(sim, "venda", "fragmento", 9999, 3)
	if M.qty(sim, "fragmento") != 2 or M.my_orders(sim).size() != 1:
		fail.call("ordem de venda não guardou os itens")
	M.cancel(sim, int(M.my_orders(sim)[0]["id"]))
	if M.qty(sim, "fragmento") != 5:
		fail.call("cancelar venda não devolveu os itens")
	# oficina
	sim.prof["gold"] = 1000
	for k in M.item(sim, "balao_pergaminho")["receita"]:
		if k != "ouro":
			M.add_item(sim.prof, k, 20)
	if not M.can_craft(sim, "balao_pergaminho") or not M.craft(sim, "balao_pergaminho").begins_with("Fabricou") or M.qty(sim, "balao_pergaminho") != 1:
		fail.call("oficina não fabricou")
	# vender o último cosmético equipado desequipa
	sim.prof["equip"]["balao"] = "balao_pergaminho"
	M.sell_now(sim, "balao_pergaminho", 1)
	if M.qty(sim, "balao_pergaminho") == 0 and sim.prof["equip"].has("balao"):
		fail.call("vendeu o item equipado e ele continuou equipado")
	# materiais da partida
	var dr: Dictionary = M.roll_drops(sim.prof, {"win": true, "hero": "brom", "k": 6})
	if int(dr.get("fragmento", 0)) < 4 or int(dr.get("ess_fogo", 0)) < 2:
		fail.call("materiais da partida: %s" % str(dr))
	# tela do mercado: desenhar cada aba não pode dar erro
	sim.city["panel"] = "loja"
	for t in ["mercado", "oficina", "inv", "ordens"]:
		sim.UIH.UICITY.UIMK.st(sim)["tab"] = t
	if errors > before:
		fail.call("erros durante o teste do mercado")
	print("   mercado: %d itens, ok = %s" % [M.catalog(sim).size(), str(errors == before)])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(M.file_path))
	M.file_path = M.FILE
	M.reset_cache()
	sim.city["panel"] = ""
	sim.accounts = old_acc
	sim.prof = old_prof
	sim.acc_name = old_name
