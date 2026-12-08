# Servidor MCP de CampusFree

## Servidor y propósito

El workspace configura `campusfree-readonly`, un servidor MCP local escrito en
Python y conectado mediante transporte `stdio`. Su propósito es permitir que un
agente consulte la estructura y fragmentos de archivos de este repositorio,
por ejemplo la especificación del MVP o la migración SQL, sin concederle
herramientas para modificar el proyecto.

El servidor es específico de CampusFree; no se conecta a servicios externos ni
a Supabase y no requiere tokens, claves ni credenciales. Expone únicamente:

- `list_project_entries`: lista el contenido visible de una carpeta del
  workspace, sin recorrer subcarpetas.
- `read_project_file`: lee un fragmento de hasta 80 líneas y 12 000 caracteres
  de un archivo de texto UTF-8.

## Configuración

La configuración versionada está en `.vscode/mcp.json`. VS Code inicia el
proceso Python `tools/campusfree_readonly_mcp.py` y le pasa la ruta del
workspace como raíz. El servidor resuelve las rutas desde esa raíz y rechaza
rutas absolutas, intentos de salir del workspace y enlaces que resuelvan fuera
del directorio del proyecto.

El archivo `.vscode/mcp.json` está permitido explícitamente por `.gitignore`;
no contiene valores de entorno ni credenciales. El servidor excluye archivos y
directorios ocultos, `.env`, `.git`, artefactos de compilación y archivos con
extensiones habituales de claves o certificados, además de nombres que
contengan `secret` o `credential`.

## Permisos y límites

Las herramientas MCP disponibles solo enumeran y leen archivos. No hay
herramientas para escribir, borrar, ejecutar comandos, consultar Supabase o
acceder a otros directorios. La configuración no incluye secretos y su alcance
de rutas se limita al workspace de CampusFree.

Este límite corresponde a las operaciones expuestas por el servidor: el
proceso Python sigue ejecutándose con los permisos del usuario de Windows y
no impone una ACL de solo lectura al sistema operativo. Por tanto, se debe
revisar el script y la configuración antes de confiar en ellos. El contenido
leído se incorpora al contexto del agente; no se deben solicitar archivos
sensibles, y los filtros de nombres no sustituyen una clasificación o revisión
de su contenido.

## Consulta de prueba y evidencias

Se comprobó el servidor por el protocolo MCP local, usando `read_project_file`
para consultar las primeras líneas de
`supabase/migrations/20261207220000_campusfree_schema.sql`. La salida de esa
consulta se obtuvo directamente con `tools/list` y `tools/call`, sin exponer
rutas locales ni secretos:

```text
$ tools/list
list_project_entries
read_project_file

$ tools/call read_project_file
1: CREATE SCHEMA IF NOT EXISTS extensions;
2: CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;
3: CREATE SCHEMA IF NOT EXISTS private;
4:
5: CREATE OR REPLACE FUNCTION private.private_hash_uuid(p_uuid text)
6: RETURNS text
7: LANGUAGE sql
8: IMMUTABLE
9: STRICT
10: SET search_path = pg_catalog, extensions
11: AS $$
12:   SELECT encode(extensions.digest(p_uuid, 'sha256'), 'hex');
13: $$;
14:
15: REVOKE ALL ON FUNCTION private.private_hash_uuid(text)
16:   FROM PUBLIC, anon, authenticated;
17:
18: CREATE TABLE public.groups (
```

Guardar las capturas verificables en:

- [evidencias/mcp_config.png](../evidencias/mcp_config.png): configuración del
  servidor `campusfree-readonly` en VS Code.
- [evidencias/mcp_uso.png](../evidencias/mcp_uso.png): consulta MCP y el
  fragmento de migración devuelto.
