extends RefCounted
# Assinatura por versão do protocolo. Gerar somente após revisar o layout e reservar nova versão.
const ASSINATURAS := {
	"aoa-lan-20": "e36bda63a0582e0965cc453f3016fc592fdbdd54cf02d1441c63cf9f22a5cc73",
	"aoa-lan-23": "7530e3f128dfe84eefa0c74f57b1472ffad855d3f69781dfd8c198709e42a506",
	"aoa-lan-24": "15846a76832d285119b87f10991694970f68cce2e39385a3071a407e364da679",
	"aoa-lan-25": "d643e54f59860ec19c9f86fb86d19024e515732ffbbc54ec7a432c4ce1c398bb",
	"aoa-lan-26": "d1d0d2c3e549aa0ae1f08e98e3c06a22a0f2dbc6203f2d5e7bbf0c0ffc8e655f",
	"aoa-lan-27": "d1d0d2c3e549aa0ae1f08e98e3c06a22a0f2dbc6203f2d5e7bbf0c0ffc8e655f",
	"aoa-lan-28": "d1d0d2c3e549aa0ae1f08e98e3c06a22a0f2dbc6203f2d5e7bbf0c0ffc8e655f",
	"aoa-lan-30": "984154af09c348639d307af09be73e5206bf0cac8aeb38ba6f5b323b672fc1ac",
	"aoa-lan-31": "984154af09c348639d307af09be73e5206bf0cac8aeb38ba6f5b323b672fc1ac",
	"aoa-lan-32": "a20126ffe0cb005e83a7b02086e6c949fc5df1de793f1d1f6880f9e943b13c63",
	"aoa-lan-33": "cb51f5121685b0bb544d96f18e374042a8331142ad70695d2eaab7b4f69d911a",
	"aoa-lan-34": "3ddd85d57da95d082f3150089d61588a6a86b8524be731d1a1f7718f24b130e6",
	"aoa-lan-35": "af81dba55273e19b91dce29816466e50c295c647fa487ecf4103b2cf9db10a05",
	"aoa-lan-36": "ef519d76de993f8c9f133a1c2bc1f151472fe661fc4bf70ac89a65ac1b4a01a2",
	"aoa-lan-29": "bbb67c95fffd3336cff92ae9bb8bd44c3fd15e838e322ef3827b93e61ef07e59",
}

static func assinatura(net) -> String:
	net.fields()
	var m = net.g.Fighter.new()
	var campos := PackedStringArray()
	for i in net._num.size():
		campos.append("num/%s/%s" % [net._num[i], type_string(net._num_t[i])])
	for k in net.CD_KEYS:
		campos.append("cd/%s/float32" % k)
	for k in net._oth:
		campos.append("oth/%s/%s" % [k, type_string(typeof(m.get(k)))])
	return "\n".join(campos).sha256_text()

static func rodar(sim) -> Array:
	var atual := assinatura(sim.net)
	if ASSINATURAS.get(sim.net.VERSION, "") != atual:
		return ["Layout Fighter inesperado para %s (%s). Revise ordem e tipos e reserve uma nova versão LAN." % [sim.net.VERSION, atual]]
	return []
