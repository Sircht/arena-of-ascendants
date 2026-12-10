extends RefCounted
# Testes do login (nucleo/accounts.gd): aviso de usuário que não existe e "lembrar senha" por 30 dias.
# Usa um arquivo de contas só do teste (as suas contas não são tocadas).
# Devolve a lista de problemas (vazia = tudo certo).

const ACC := preload("res://nucleo/accounts.gd")
const ARQ := "user://teste_login_contas.cfg"


static func rodar() -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Login: " + s)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	var a = ACC.new(ARQ)
	if a.register("Heroi_Teste", "senha123", "senha123") != "":
		falha.call("não criou a conta de teste")
	# nome errado: avisa que o usuário não existe
	if a.login("Ninguem_Aqui", "senha123") != "Esse usuário não existe.":
		falha.call("nome errado não disse 'Esse usuário não existe.'")
	if a.login("Heroi_Teste", "errada99") != "Senha incorreta.":
		falha.call("senha errada não disse 'Senha incorreta.'")
	if a.login("heroi_teste", "senha123") != "":
		falha.call("login certo falhou")
	# lembrar: a senha nunca vai para o arquivo
	a.remember("Heroi_Teste")
	var txt := FileAccess.get_file_as_string(ARQ)
	if "senha123" in txt:
		falha.call("a senha apareceu em texto puro no arquivo")
	if a.remembered_user() != "Heroi_Teste":
		falha.call("conta lembrada não foi encontrada")
	if a.login_remembered("Heroi_Teste") != "":
		falha.call("não entrou sem senha com a conta lembrada")
	if a.login_remembered("Outro") == "":
		falha.call("entrou sem senha numa conta que não é a lembrada")
	# vence em 30 dias
	var ate := int(a.cf.get_value("u_heroi_teste", "remember_until", 0))
	var esperado := int(Time.get_unix_time_from_system()) + ACC.REMEMBER_DAYS * 86400
	if absi(ate - esperado) > 60:
		falha.call("validade do 'lembrar' não é de %d dias" % ACC.REMEMBER_DAYS)
	# vencido: some
	a.cf.set_value("u_heroi_teste", "remember_until", int(Time.get_unix_time_from_system()) - 1)
	a.cf.save(ARQ)
	if a.remembered_user() != "":
		falha.call("'lembrar' vencido continuou valendo")
	# código adulterado: não vale
	a.remember("Heroi_Teste")
	a.cf.set_value("meta", "remember_token", "0000")
	a.cf.save(ARQ)
	if a.remembered_user() != "":
		falha.call("código adulterado foi aceito")
	# trocar a senha e sair da conta apagam o 'lembrar'
	a.remember("Heroi_Teste")
	a.reset_password("Heroi_Teste", "nova1234", "nova1234")
	if a.remembered_user() != "":
		falha.call("trocar a senha não apagou o 'lembrar'")
	a.remember("Heroi_Teste")
	a.forget()
	if a.remembered_user() != "":
		falha.call("sair da conta não apagou o 'lembrar'")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	print("   login: ok = %s" % str(problemas.is_empty()))
	return problemas
