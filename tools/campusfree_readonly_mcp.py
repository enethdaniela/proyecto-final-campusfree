import json
import sys
from pathlib import Path, PureWindowsPath


ROOT = Path(sys.argv[1]).resolve(strict=True)
MAX_LINES = 80
MAX_CHARACTERS = 12000
MAX_FILE_BYTES = 1_000_000
BLOCKED_DIRECTORIES = {".git", ".dart_tool", "build", "coverage", "node_modules"}
BLOCKED_SUFFIXES = {".key", ".pem", ".p12", ".pfx", ".jks", ".keystore"}
BLOCKED_SENSITIVE_NAMES = {
    "key.properties",
    "id_rsa",
    "id_ed25519",
    "id_ecdsa",
    "id_dsa",
    "id_rsa_sk",
    "id_ed25519_sk",
    "id_ecdsa_sk",
}


def is_blocked(name):
    lowered = name.lower()
    return (
        name.startswith(".")
        or lowered in BLOCKED_DIRECTORIES
        or lowered in BLOCKED_SENSITIVE_NAMES
        or any(
            lowered.startswith(sensitive_name + separator)
            for sensitive_name in BLOCKED_SENSITIVE_NAMES
            for separator in (".", "_", "-")
        )
        or lowered.endswith(".env")
        or ".env." in lowered
        or any(lowered.endswith(suffix) for suffix in BLOCKED_SUFFIXES)
        or "secret" in lowered
        or "credential" in lowered
    )


def resolve_project_path(value):
    if not isinstance(value, str) or not value:
        raise ValueError("relative_path debe ser una ruta relativa no vacía.")
    if PureWindowsPath(value).is_absolute() or PureWindowsPath(value).drive:
        raise ValueError("Solo se permiten rutas relativas al workspace.")
    parts = value.replace("\\", "/").split("/")
    if any(part == ".." for part in parts):
        raise ValueError("No se permiten rutas fuera del workspace.")
    if any(is_blocked(part) for part in parts if part not in ("", ".")):
        raise ValueError("La ruta está excluida del acceso MCP.")

    candidate = (ROOT / value).resolve(strict=True)
    try:
        candidate.relative_to(ROOT)
    except ValueError as error:
        raise ValueError("La ruta debe permanecer dentro del workspace.") from error
    resolved_parts = candidate.relative_to(ROOT).parts
    if any(is_blocked(part) for part in resolved_parts):
        raise ValueError("La ruta está excluida del acceso MCP.")
    return candidate


def validate_arguments(arguments, allowed):
    if not isinstance(arguments, dict):
        raise ValueError("Los argumentos de la herramienta deben ser un objeto.")
    if set(arguments) - allowed:
        raise ValueError("La herramienta recibió argumentos no permitidos.")


def tool_definitions():
    return [
        {
            "name": "list_project_entries",
            "description": (
                "Lista de forma no recursiva los archivos y carpetas visibles "
                "dentro del workspace CampusFree."
            ),
            "inputSchema": {
                "type": "object",
                "properties": {
                    "relative_path": {
                        "type": "string",
                        "description": "Carpeta relativa al workspace; usa . para la raíz.",
                    }
                },
                "additionalProperties": False,
            },
        },
        {
            "name": "read_project_file",
            "description": (
                "Lee un fragmento de un archivo de texto dentro del workspace. "
                "No permite escribir ni leer archivos excluidos."
            ),
            "inputSchema": {
                "type": "object",
                "properties": {
                    "relative_path": {
                        "type": "string",
                        "description": "Ruta de archivo relativa al workspace.",
                    },
                    "start_line": {
                        "type": "integer",
                        "minimum": 1,
                        "default": 1,
                    },
                    "max_lines": {
                        "type": "integer",
                        "minimum": 1,
                        "maximum": MAX_LINES,
                        "default": 40,
                    },
                },
                "required": ["relative_path"],
                "additionalProperties": False,
            },
        },
    ]


def list_project_entries(arguments):
    validate_arguments(arguments, {"relative_path"})
    relative_path = arguments.get("relative_path", ".")
    directory = resolve_project_path(relative_path)
    if not directory.is_dir():
        raise ValueError("La ruta solicitada no es una carpeta.")

    entries = []
    for entry in sorted(directory.iterdir(), key=lambda item: item.name.lower()):
        if is_blocked(entry.name):
            continue
        if entry.is_dir():
            kind = "directorio"
        elif entry.is_file():
            kind = "archivo"
        else:
            continue
        entries.append("{}\t{}".format(kind, entry.name))
    return "\n".join(entries) if entries else "(sin entradas visibles)"


def read_project_file(arguments):
    validate_arguments(arguments, {"relative_path", "start_line", "max_lines"})
    file_path = resolve_project_path(arguments.get("relative_path"))
    if not file_path.is_file():
        raise ValueError("La ruta solicitada no es un archivo.")
    if file_path.stat().st_size > MAX_FILE_BYTES:
        raise ValueError("El archivo supera el límite de lectura de 1 MB.")

    start_line = arguments.get("start_line", 1)
    max_lines = arguments.get("max_lines", 40)
    if isinstance(start_line, bool) or not isinstance(start_line, int) or start_line < 1:
        raise ValueError("start_line debe ser un entero mayor o igual a 1.")
    if isinstance(max_lines, bool) or not isinstance(max_lines, int):
        raise ValueError("max_lines debe ser un entero.")
    if not 1 <= max_lines <= MAX_LINES:
        raise ValueError("max_lines debe estar entre 1 y {}.".format(MAX_LINES))

    try:
        lines = file_path.read_text(encoding="utf-8").splitlines()
    except UnicodeDecodeError as error:
        raise ValueError("El archivo no es texto UTF-8 legible.") from error

    selected = lines[start_line - 1 : start_line - 1 + max_lines]
    numbered = [
        "{}: {}".format(start_line + index, line)
        for index, line in enumerate(selected)
    ]
    result = "\n".join(numbered)
    if len(result) > MAX_CHARACTERS:
        result = result[:MAX_CHARACTERS] + "\n[fragmento truncado]"
    return result or "(sin contenido en el rango solicitado)"


def send(message):
    sys.stdout.write(json.dumps(message, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def handle_request(message):
    request_id = message.get("id")
    method = message.get("method")
    params = message.get("params") or {}

    if method == "initialize":
        return {
            "jsonrpc": "2.0",
            "id": request_id,
            "result": {
                "protocolVersion": params.get("protocolVersion", "2024-11-05"),
                "capabilities": {"tools": {"listChanged": False}},
                "serverInfo": {
                    "name": "campusfree-readonly",
                    "version": "1.0.0",
                },
            },
        }
    if method == "ping":
        return {"jsonrpc": "2.0", "id": request_id, "result": {}}
    if method == "tools/list":
        return {
            "jsonrpc": "2.0",
            "id": request_id,
            "result": {"tools": tool_definitions()},
        }
    if method == "tools/call":
        arguments = params.get("arguments") or {}
        tool_name = params.get("name")
        try:
            if tool_name == "list_project_entries":
                result = list_project_entries(arguments)
            elif tool_name == "read_project_file":
                result = read_project_file(arguments)
            else:
                raise ValueError("Herramienta MCP desconocida.")
        except (OSError, ValueError) as error:
            return {
                "jsonrpc": "2.0",
                "id": request_id,
                "result": {
                    "content": [{"type": "text", "text": str(error)}],
                    "isError": True,
                },
            }
        return {
            "jsonrpc": "2.0",
            "id": request_id,
            "result": {
                "content": [{"type": "text", "text": result}],
                "isError": False,
            },
        }
    if request_id is not None:
        return {
            "jsonrpc": "2.0",
            "id": request_id,
            "error": {"code": -32601, "message": "Method not found"},
        }
    return None


def main():
    sys.stdin.reconfigure(encoding="utf-8")
    sys.stdout.reconfigure(encoding="utf-8")
    for line in sys.stdin:
        try:
            message = json.loads(line)
        except json.JSONDecodeError:
            send(
                {
                    "jsonrpc": "2.0",
                    "id": None,
                    "error": {"code": -32700, "message": "Parse error"},
                }
            )
            continue

        if not isinstance(message, dict):
            continue
        response = handle_request(message)
        if response is not None:
            send(response)


if __name__ == "__main__":
    main()
