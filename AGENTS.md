# Guía para agentes y colaboradores

Estas reglas aplican a cualquier agente o persona que trabaje en este
repositorio:

- **No hagas push directo a `main`.** Abre un PR desde tu rama. Antes de integrarlo,
  la otra persona del equipo revisa el cambio y los checks requeridos deben pasar.
- **Trabaja en ramas pequeñas y enfocadas**, con cambios acotados a una tarea.
- **Nunca guardes secretos ni archivos `.env`** en el repositorio, commits,
  registros o evidencias. Usa `.env.example` con nombres y valores ficticios.
- **Antes de añadir una dependencia**, verifica que sea necesaria, que sea
  compatible con el proyecto y que su licencia y mantenimiento sean adecuados.
  Explica el motivo en el cambio.
- **Pide confirmación antes de modificar la arquitectura o eliminar archivos.**
  No interpretes una tarea acotada como autorización para hacer esos cambios.
- Mantén la documentación relacionada actualizada y verifica los cambios con
  las comprobaciones pertinentes antes de proponerlos.
- No inventes decisiones pendientes: registra las opciones y solicita acuerdo
  del equipo cuando una decisión afecte al alcance o diseño del proyecto.

## Especificación y estructura

- Antes de implementar una funcionalidad, lee `spec/spec.md` y localiza el
  requisito y el escenario BDD que vas a cubrir. Si falta alguno, acuerda y
  documenta el comportamiento antes de programarlo.
- Consulta `docs/arquitectura.md` para ubicar el cambio. En `lib/`,
  `presentation/` contiene pantallas y viewmodels, `domain/` las reglas y
  contratos, y `data/` las implementaciones de persistencia.
- Coloca las pruebas en `test/`, con archivos que terminen en `_test.dart`.
  En Dart usa `lowercase_with_underscores` para archivos y directorios,
  `UpperCamelCase` para tipos y `lowerCamelCase` para funciones y variables.
- Guarda decisiones y uso de IA en `docs/`, workflows en
  `.github/workflows/` y capturas verificables en `evidencias/`.
- Verifica los paquetes de Dart en pub.dev y en la documentación de su
  mantenedor antes de añadirlos a `pubspec.yaml`.
