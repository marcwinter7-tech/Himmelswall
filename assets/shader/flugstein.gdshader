shader_type spatial;
// Fliegende Quader beim Hochbau, bemalt wie die Mauer an ihrem Ruheplatz. Ein MultiMesh, ein Zeichenaufruf.
render_mode cull_back, world_vertex_coords;
#define FLUG
#include "mauerstein.gdshaderinc"
