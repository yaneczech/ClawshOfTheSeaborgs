shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
stencil_mode write, compare_always, 1;      // see line.gdshader
#include "res://game/shaders/borg.gdshaderinc"
