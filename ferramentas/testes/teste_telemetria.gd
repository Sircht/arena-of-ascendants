extends RefCounted
# Telemetria geral: opt-in desligado, herói escolhido e schema sem leitura pública.
static func rodar(_sim) -> Array:
	var problemas: Array = []
	var cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/telemetria.json"))
	if not cfg is Dictionary or cfg.get("opt_in_padrao", true) != false:
		problemas.append("Telemetria: opt-in precisa nascer desligado")
	var pause := FileAccess.get_file_as_string("res://interface/ui_pause.gd")
	if not pause.contains("\"compartilhar\": false") or not pause.contains("Enviar dados anônimos"):
		problemas.append("Telemetria: toggle das configurações fora do padrão opt-in")
	var tel := FileAccess.get_file_as_string("res://nucleo/telemetria.gd")
	if not tel.contains("heroi_escolhido") or tel.contains("compartilhar\", true"):
		problemas.append("Telemetria: evento de herói ou padrão desligado faltando")
	var sql := FileAccess.get_file_as_string("res://supabase/schema.sql")
	if not sql.contains("telemetria_resumo") or not sql.contains("revoke all on public.telemetria_resumo"):
		problemas.append("Telemetria: schema ou resumo privado faltando")
	return problemas
