extends CanvasLayer
## Filtro de paleta para toda la pantalla (shaders/paleta.gdshader).
##
## En la web se apaga: según el navegador y la tarjeta gráfica, la copia de la
## pantalla llega en otro espacio de color y el filtro lo volvía todo gris. Los
## modelos y la interfaz ya usan los colores de la paleta, así que se ve igual.


func _ready() -> void:
	if OS.has_feature("web"):
		($Paleta as ColorRect).visible = false
