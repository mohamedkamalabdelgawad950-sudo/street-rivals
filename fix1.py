t = 'scripts/textures.gd'
s = open(t).read()
s = s.replace("\tvar tex := ImageTexture.create_from_image(img)\n\ttex.set_size_override(size, size)\n\treturn tex", "\treturn ImageTexture.create_from_image(img)")
s = s.replace("\tvar t := ImageTexture.create_from_image(img)\n\tt.set_size_override(size, size)\n\treturn t", "\treturn ImageTexture.create_from_image(img)")
open(t, 'w').write(s)

p = 'scripts/main.gd'
s = open(p).read()
old = "\tvar bm := StandardMaterial3D.new()\n\tbm.vertex_color_use_as_albedo = true\n\tbm.roughness = 0.8"
new = ("\tvar bm := StandardMaterial3D.new()\n"
       "\tbm.vertex_color_use_as_albedo = true\n"
       "\tbm.albedo_texture = GameTextures.windows()\n"
       "\tbm.emission_enabled = true\n"
       "\tbm.emission_texture = GameTextures.windows()\n"
       "\tbm.emission_energy_multiplier = 1.5\n"
       "\tbm.uv1_scale = Vector3(2.0, 6.0, 1.0)\n"
       "\tbm.roughness = 0.8")
assert old in s
s = s.replace(old, new)
open(p, 'w').write(s)
print("fixed")
