// Porta de entrada da biblioteca: classe nova entra aqui.
#include "faiscas.h"
#include "mapa.h"
#include "nevoa.h"
#include "pano.h"

#include <gdextension_interface.h>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>

using namespace godot;

static void ligar(ModuleInitializationLevel nivel) {
	if (nivel == MODULE_INITIALIZATION_LEVEL_SCENE) {
		GDREGISTER_CLASS(FaiscasNativas);
		GDREGISTER_CLASS(MapaNativo);
		GDREGISTER_CLASS(NevoaNativa);
		GDREGISTER_CLASS(PanoNativo);
	}
}

static void desligar(ModuleInitializationLevel) {}

extern "C" GDExtensionBool GDE_EXPORT contas_iniciar(GDExtensionInterfaceGetProcAddress pegar, GDExtensionClassLibraryPtr biblioteca, GDExtensionInitialization *saida) {
	GDExtensionBinding::InitObject inicio(pegar, biblioteca, saida);
	inicio.register_initializer(ligar);
	inicio.register_terminator(desligar);
	inicio.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return inicio.init();
}
