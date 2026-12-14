# Público do anel de fora (KayKit Adventurers 2.0 FREE)

Origem: **KayKit : Adventurers Character Pack 2.0 (FREE)**, criado por Kay Lousberg
(www.kaylousberg.com), enviado por Christopher em 14/12/2026.

Licença: **CC0 1.0 Universal (domínio público)** — http://creativecommons.org/publicdomain/zero/1.0/
Livre para uso pessoal, educacional e comercial; crédito opcional: "Kay Lousberg, www.kaylousberg.com".

Selecionado do pack (o resto ficou de fora, não está no repositório):

| Arquivo aqui | Original no pack |
| --- | --- |
| knight.glb, barbarian.glb, mage.glb, ranger.glb, rogue.glb, rogue_hooded.glb | Characters/gltf/*.glb (textura embutida) |
| anim_geral.glb | Animations/gltf/Rig_Medium/Rig_Medium_General.glb (Idle_A, Idle_B, Interact, Use_Item...) |

Uso: `arena3d/mapa_modular.gd` → `_publico()`. Só visual (sem colisão), na beira das plataformas
do anel de fora da Arena dos Anéis, virados para a arena. Desliga com `-- --sem-publico`.
