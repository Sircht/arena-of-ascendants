extends RefCounted
# Teste do cliente Supabase (nucleo/supabase_cliente.gd), parte sem rede:
# validação, recusa de chave secreta e tradução de erro do banco.
# O fluxo completo com transporte falso fica em ferramentas/testar_supabase.gd.

const SUPA := preload("res://nucleo/supabase_cliente.gd")


static func rodar() -> Array:
	var problemas: Array = []
	var c = SUPA.new(null, {"ligado": false})
	if c.configurado():
		problemas.append("supabase: desligado não pode estar configurado")
	if c.validar_nome("Saint") != "" or c.validar_nome("ab") != "nome_invalido" or c.validar_nome("admin") != "nome_reservado":
		problemas.append("supabase: validação de nome errada")
	if c.validar_email("a@b.com") != "" or c.validar_email("sem-arroba") != "email_invalido":
		problemas.append("supabase: validação de e-mail errada")
	if c.validar_senha("12345") != "senha_curta" or c.validar_senha("123456", "123457") != "senhas_diferentes":
		problemas.append("supabase: validação de senha errada")
	if c.validar_senha("x".repeat(33)) != "senha_longa":
		problemas.append("supabase: senha máxima tem que casar com a conta local (32)")
	var secreto = SUPA.new(null, {"ligado": true, "url": "https://x.supabase.co", "chave_publica": "sb_" + "secret_teste"})
	if secreto.configurado():
		problemas.append("supabase: chave secreta tinha que ser recusada")
	var publico = SUPA.new(null, {"ligado": true, "url": "https://x.supabase.co", "chave_publica": "sb_publishable_ok"})
	if not publico.configurado():
		problemas.append("supabase: chave publishable tinha que ser aceita")
	if SUPA.codigo_de_erro(409, {"code": "23505", "message": "duplicate key value violates unique constraint perfis_nome_unico"}) != "nome_em_uso":
		problemas.append("supabase: nome duplicado tinha que virar nome_em_uso")
	if SUPA.codigo_de_erro(0, {}) != "sem_conexao":
		problemas.append("supabase: sem rede tinha que virar sem_conexao")
	if SUPA.codigo_de_erro(400, {"msg": "Invalid login credentials"}) != "senha_incorreta":
		problemas.append("supabase: login inválido tinha que virar senha_incorreta")
	c.free()
	secreto.free()
	publico.free()
	return problemas
