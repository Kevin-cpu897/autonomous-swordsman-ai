# Autonomous Swordsman AI (Roblox)

Espadachín autónomo para una **experiencia propia o un entorno de pruebas autorizado**.
Usa sólo las acciones que tu propio juego expone al NPC. No hace exploits, no inyecta
código en otros juegos y no toca clientes de otros jugadores.

## Estructura

```
src/shared/SwordsmanCore/   Lógica pura (sin API de Roblox, probable fuera de Studio)
  Config.lua        acciones (M1, M2, F, Q, Shift, T, Espacio, R), dificultades, aprendizaje
  Styles.lua        7 estilos de combate (agresivo, defensivo, ..., impredecible)
  Personality.lua   4 temperamentos (disciplinado, orgulloso, cauteloso, curioso)
  Perception.lua    distancias, amenazas con tiempo de impacto, castigo, ventaja
  Memory.lua        EMA por acción, patrones por enemigo, errores, lecciones, estadísticas
  Decision.lua      sistema de utilidad: puntúa acciones y "Esperar" es una opción real
  Narrator.lua      frases según personalidad y estado interno
  Brain.lua         orquestador y modos: off / auto / paused / manual / shared
src/server/Swordsman/       Sensores, adaptador de acciones, controlador y punto de entrada
src/client/Panel.client.lua Panel de control (sólo envía comandos y muestra estado)
tests/                      Arnés que ejecuta los módulos reales fuera de Studio
```

## Contrato con tu juego

- **Acciones salientes:** `ServerStorage.SwordsmanActions` (BindableEvent).
  Se dispara `(npcModel, actionName)`. Tu combate la escucha y aplica sus reglas.
- **Resultados entrantes:** `ServerStorage.SwordsmanOutcome` (BindableEvent).
  Se dispara `(npcModel, tipo, acción, daño, enemyId, kind)`, con tipo
  `hit | whiff | dodged | perfect_dodge | blocked | countered | hit_taken`.
- **Atributos de enemigos** (los escribe tu combate en el modelo del enemigo):
  `Attacking`, `AttackKind` (`light|heavy|ult`), `AttackStartedAt`, `AttackEta`, `RecoveringUntil`.
- **Atributos del NPC:** `Stamina`, `MaxStamina`, `UltCharge`.

## Puesta en marcha

1. Instala [Rojo](https://rojo.space) y el plugin en Studio.
2. `rojo serve` y conecta desde Studio.
3. Crea `Workspace.SwordsmanArena` con un `Model` llamado `Swordsman` (Humanoid + HumanoidRootPart)
   y los enemigos de prueba en la misma carpeta.
4. Conecta tu sistema de combate a los dos BindableEvents de arriba.
5. Prueba en un servidor privado.

## Pruebas (fuera de Studio)

Requiere Python 3 con `lupa` (`pip install lupa`).

```
python3 tests/run.py core_test.lua    # 28 pruebas de comportamiento
python3 tests/run.py eta.lua          # regresión: tiempo de impacto con reacción retrasada
python3 tests/run.py sim.lua          # simulación de combate por estilo
python3 tests/run.py syntax.lua       # sintaxis de los módulos núcleo
python3 tests/run.py syntax_all.lua   # sintaxis de servidor y cliente
```

## Limitaciones conocidas

- La simulación no tiene modelo de daño: mide ritmo y variedad, no eficacia en combate.
- La IA sólo ve lo que tu juego le expone mediante atributos. Si no escribes `AttackEta`,
  la esquiva se calcula con un valor por defecto.
- Los sensores de obstáculos y la lectura de atributos no se han probado dentro de Studio.
- La memoria se guarda en DataStore por jugador dueño de la arena; la personalidad es una simulación.
