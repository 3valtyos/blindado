#!/usr/bin/env bash
# Hook PostToolUse: formatea y revisa con lint cada .gd que Claude edita.
# Si gdtoolkit no está instalado, no hace nada.
entrada=$(cat)
archivo=$(printf '%s' "$entrada" | sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)

case "$archivo" in
  *.gd) ;;
  *) exit 0 ;;
esac

command -v gdformat >/dev/null 2>&1 && gdformat "$archivo" >/dev/null 2>&1

if command -v gdlint >/dev/null 2>&1; then
  if ! salida=$(gdlint "$archivo" 2>&1); then
    echo "gdlint encontró problemas en $archivo:" >&2
    echo "$salida" >&2
    exit 2   # Le devuelve el error a Claude para que lo corrija
  fi
fi
exit 0
