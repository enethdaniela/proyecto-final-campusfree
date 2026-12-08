# Hook de calidad

El bloque avanzado elegido ejecuta formato, análisis y pruebas mediante
`.githooks/pre-commit` y `tools/check_staged_quality.py`. Requiere Python 3,
Git y Flutter 3.47.7 en PATH. El hook busca `python3` y después `python`,
comprueba que el intérprete sea Python 3 y utiliza el primero válido. Si no
encuentra ninguno, detiene el commit con un mensaje de instalación.

## Activación

Desde la raíz del clon, ejecuta el siguiente comando.

```sh
git config --local core.hooksPath .githooks
```

La configuración local pertenece al clon y se comparte con sus worktrees.
La ruta relativa permite que cada checkout use la versión del hook que
contiene. Git ejecuta el hook antes de crear un commit.

Para ejecutarlo manualmente sobre el índice actual, usa este comando.

```sh
git hook run pre-commit
```

## Comprobaciones

El script exporta el índice mediante `git checkout-index` a una carpeta
temporal. Allí restaura las dependencias bloqueadas, comprueba formato,
ejecuta `flutter analyze --fatal-infos --fatal-warnings` y `flutter test`.
El primer fallo devuelve un código distinto de cero y detiene el commit.

Esta copia permite validar cambios preparados parcialmente. Las ediciones
adicionales del árbol de trabajo se incorporan a la verificación cuando
se agregan al índice. La carpeta temporal se retira al terminar. Las variables
locales de Git se eliminan del entorno de las herramientas de Flutter para
que consulten su propio SDK correctamente.

## Evidencia

`evidencias/hooks_verificacion.txt` contiene la ejecución real del hook con
un índice válido y el intento de commit rechazado con una prueba fallida en
un repositorio temporal. La prueba usa datos ficticios y el commit fallido
termina antes de crear HEAD. La revisión posterior registra seis casos de
selección y error de intérprete mediante PATH controlado y la ejecución real
del índice consolidado con `main`, con 66 pruebas aprobadas.

El hook es una comprobación local configurable. Git permite omitir hooks y
la configuración se instala en cada clon. El CI del proyecto verifica formato,
análisis y pruebas en los PR.

## Fuentes

- [Eventos y códigos de salida de los hooks de Git](https://git-scm.com/docs/githooks)
- [Configuración core.hooksPath](https://git-scm.com/docs/git-config#Documentation/git-config.txt-corehooksPath)
