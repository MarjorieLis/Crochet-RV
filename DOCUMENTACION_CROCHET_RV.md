# Documentación Técnica y Funcional — Crochet RV

## 1. Descripción general del aplicativo

**Crochet RV** es un aplicativo educativo de **Realidad Virtual (RV) inmersiva** diseñado para enseñar los fundamentos prácticos del tejido a crochet paso a paso en **Meta Quest 3**, utilizando **seguimiento de manos nativo (Hand Tracking)** sin necesidad de mandos físicos ni materiales reales.

El usuario trabaja sentado frente a un taller virtual 3D completamente interactivo, guiado por una mascota animada (**Ovillín**), ayudas visuales espaciales (tarjetas ilustradas, trayectorias de puntos 3D, aros objetivo y etiquetas flotantes), retroalimentación sonora procedural y un sistema automático de evaluación y registro de métricas por participante.

---

## 2. Herramientas, tecnologías y entorno de desarrollo

| Categoría | Herramienta / Tecnología | Versión / Configuración | Uso en el proyecto |
|---|---|---|---|
| **Motor 3D / RV** | **Godot Engine** | `4.7.2-stable` (perfil `Mobile`) | Desarrollo de la escena 3D, lógica de interacción, UI espacial y exportación a Android/Quest. |
| **Lenguaje** | **GDScript** | Godot 4.x | Programación modular de mecánicas de crochet, seguimiento de manos, malla del hilo, audio y métricas. |
| **Estándar XR** | **OpenXR** | Nativo en Godot 4.7 | Renderizado estereoscópico, espacio de referencia local y seguimiento de articulaciones de las manos (`XRHandModifier3D` / `XRHandTracker`). |
| **Plugin XR** | **Godot OpenXR Vendors Plugin** | `addons/godotopenxrvendors` | Integración específica con Meta Quest 2 / 3 / Pro (Hand Tracking de alta frecuencia y configuración del manifiesto Meta XR). |
| **Motor de física** | **Jolt Physics** | Integrado en Godot 4.7 | Gestión física ligera del entorno y colisiones de referencia. |
| **Renderizado** | **Vulkan Mobile / D3D12** | `mobile` + compresión `ETC2/ASTC` | Optimización gráfica para visor móvil autónomo (Meta Quest 3). |
| **Modelado 3D** | **Blender** (formato `.glb`) | glTF 2.0 binario | Integración de mobiliario 3D del taller (`table.glb`, `woven-basket-round.glb`). |
| **Empaquetado Android** | **Android SDK + Gradle** | Gradle `8.11.1`, `arm64-v8a` | Compilación y firma del paquete instalable `CrochetRV_PruebaXR.apk` (`com.crochetrv.aplicacion`). |
| **Dispositivo destino** | **Meta Quest 3** | Horizon OS (Android arm64) | Ejecución autónoma en RV inmersiva con seguimiento óptico de manos. |
| **Depuración y datos** | **ADB (Android Debug Bridge)** | Android SDK `platform-tools` | Instalación, pruebas y extracción de métricas (`CSV` y `JSON`) desde la memoria interna del visor. |
| **Control de versiones** | **Git + GitHub** | Rama `main` | Respaldo y trazabilidad del código fuente y recursos en `https://github.com/MarjorieLis/Crochet-RV.git`. |

---

## 3. Arquitectura del proyecto

```mermaid
flowchart TD
    A["prueba_xr.tscn (Escena Principal RV)"] --> B["prueba_xr.gd (Controlador XR, Etapas y UI 3D)"]
    B --> C["hilo_xr.gd (Simulación geométrica y malla tubular del hilo)"]
    B --> D["materiales_visuales_xr.gd (Materiales y geometría procedural)"]
    B --> E["sonido_xr.gd (Audio procedural sintetizado)"]
    B --> F["progreso_xr.gd (Evaluación, estrellas y exportación CSV/JSON)"]
    B --> G["OpenXR Hand Tracking (Mano izquierda + Mano derecha)"]
    A --> H["Assets 3D y 2D (Mesa, Canasta, Guías visuales, Branding)"]
```

### Módulos principales del proyecto

| Archivo | Responsabilidad |
|---|---|
| `project.godot` | Configuración del motor, perfil `Mobile`, Jolt Physics, OpenXR con Hand Tracking, ícono y escena principal. |
| `export_presets.cfg` | Perfil de exportación Android para Meta Quest 3 (`arm64-v8a`, Meta XR Plugin, íconos adaptativos de Crochet RV). |
| `prueba_xr.tscn` | Escena principal del taller 3D (origen XR, cámaras, seguimiento de manos, mesa, canasta, lámpara, ovillo y ganchillo). |
| `prueba_xr.gd` | Núcleo interactivo: detección de agarre, pose ergonómica del ganchillo, anillo guía-hilo, máquina de estados de las 4 etapas, modo *Ver Demo*, Ovillín, paneles 3D, recompensas y manejo de errores. |
| `hilo_xr.gd` | Generación procedural de la malla tubular del hilo con textura trenzada, lazos, nudo deslizado, eslabones de cadeneta en V, puntos bajos, deformación continua en tiempo real y sanitización de geometría. |
| `materiales_visuales_xr.gd` | Construcción procedural del ganchillo ergonómico a escala real (~15.5 cm), textura trenzada del ovillo y paleta de colores de lana. |
| `sonido_xr.gd` | Síntesis de audio en tiempo real (`AudioStreamGenerator`) para clics, avance de paso, éxito, alertas suaves y voz de Ovillín en Quest 3. |
| `progreso_xr.gd` | Cálculo de estrellas por etapa, control de tiempos por etapa y subpaso, conteo de errores y persistencia automática en `JSON` y `CSV`. |

---

## 4. Entorno virtual 3D e interfaz espacial (UI 3D)

### Elementos del taller 3D
- **Estación de trabajo:** mesa de madera (`table.glb`) con tapete mate de bajo reflejo, canasta tejida (`woven-basket-round.glb`) con mini ovillos decorativos y lámpara de escritorio con iluminación cálida.
- **Ovillo interactivo:** ubicado al alcance del usuario sentado, con **4 colores seleccionables** en tiempo real (*Lila*, *Celeste*, *Coral* y *Menta*).
- **Ganchillo ergonómico 3D:** modelado a escala real con mango verde ergonómico y punta metálica curva; al sujetarlo con la mano derecha adopta automáticamente una pose por la parte plana, como lápiz o como cuchillo, suavizada con tiempo de gracia (`0.48 s`) ante breves pérdidas de tracking.
- **Anillo guía-hilo:** aro virtual sobre el dedo índice izquierdo (dorado en espera, verde al enganchar la lana) que facilita guiar y tensar la hebra en RV sin fricción física real.

### Paneles e interfaz inmersiva
- **Ovillín (mascota guía):** ovillo animado en color dorado durazno que flota frente al usuario, acompaña con instrucciones claras en globo de texto, sintetizador de voz (TTS en español cuando está disponible) o sonido característico propio; tocarlo repite la última indicación.
- **Barra superior de progreso:** muestra la etapa activa, estrellas acumuladas (`0/12`), contador de errores, tiempo transcurrido y barra de avance.
- **Selector de etapas (izquierda):** permite saltar o repasar libremente `0. Postura`, `1. Nudo`, `2. Cadeneta` y `3. P. Bajo`, marcando con `✓` las completadas.
- **Selector de color de lana (izquierda superior):** cambia el color del ovillo y del hilo tejido en vivo.
- **Panel de acciones (derecha):** botones táctiles `Ver Demo` / `Practicar`, `Reiniciar` y `Resumen`.
- **Bandeja *Mis Recompensas* (arriba a la derecha):** desbloquea 4 miniaturas 3D temáticas de crochet conforme se supera cada etapa: mini ganchillo (*Postura*), marcador de puntos (*Nudo*), mini madeja (*Cadeneta*) y mini flor tejida (*Punto bajo*).
- **Guía ilustrada de Etapa 0 (`PanelGuiaPostura` + `EtiquetaObjetivo3D`):** tarjeta paso a paso con 3 láminas ilustradas (`guia_postura_1.png`, `guia_postura_2.png`, `guia_postura_3.png`), lista de control `1 → 2 → 3` y etiquetas compactas flotantes sobre cada objetivo.

---

## 5. Flujo pedagógico: Las 4 etapas de aprendizaje

```mermaid
flowchart LR
    E0["0. Postura y agarre"] --> E1["1. Nudo deslizado"]
    E1 --> E2["2. Cadeneta (3 eslabones)"]
    E2 --> E3["3. Punto bajo (2 puntos)"]
    E3 --> FIN["Pieza tejida sobre la mesa + Recompensa final"]
```

### Etapa 0 — Postura y agarre
1. **Tomar el ganchillo:** sujetar el mango verde con la mano derecha por la parte plana, como lápiz o como cuchillo (guía ilustrada Paso 1 + etiqueta `Toma aquí ↓`).
2. **Enganchar la hebra:** llevar el anillo dorado del índice izquierdo hacia el aro brillante sobre la lana tendida siguiendo la ruta de puntos (guía Paso 2 + etiqueta `Toca aquí ↓`).
3. **Tensar con el índice izquierdo:** tras una pausa de confirmación (`1.05 s`) en la que el anillo se torna verde y la lana pasa por su centro, levantar el índice y sostener la tensión `1.10 s` (guía Paso 3 + etiqueta `Sube ↑`).

### Etapa 1 — Nudo deslizado
1. Acercar la hebra al dedo índice izquierdo.
2. Enrollar la lana alrededor del dedo formando el lazo circular (con trayectoria 3D progresiva).
3. Introducir la punta del ganchillo dentro del círculo.
4. Enganchar la hebra de trabajo.
5. Sacar la lazada hacia afuera sin soltar el ganchillo.
6. Ajustar el nudo alrededor del cuello del ganchillo.

### Etapa 2 — Cadeneta
1. Confirmar postura y tensión con el anillo en el índice izquierdo.
2. **Tomar lazada (yarn over):** rodear la hebra tensada con la punta del ganchillo siguiendo la trayectoria curva.
3. **Pasar lazada:** jalar hacia atrás para formar cada eslabón en V.
4. Repetir hasta completar **3 eslabones de cadeneta**.

### Etapa 3 — Punto bajo
1. Introducir el ganchillo por el **eslabón resaltado en celeste** de la cadeneta base.
2. Realizar la **primera lazada** y sacar el primer lazo (quedando 2 aros en el ganchillo).
3. Realizar la **segunda lazada** y jalar para cerrar el punto bajo.
4. Completar **2 puntos bajos**; al finalizar, la pieza tejida se suelta y queda exhibida sobre la mesa junto con la celebración de partículas y el cuarto trofeo.

---

## 6. Modo demostración, retroalimentación y métricas

- **Modo demostración 3D (`Ver Demo`):** reproduce una animación continua del ganchillo y del hilo ejecutando la técnica de la etapa activa para que el estudiante observe el movimiento antes de practicar.
- **Sistema de evaluación por estrellas:** cada etapa otorga entre `1` y `3` estrellas según el número de errores cometidos (`0–1` errores = 3★, `2–3` errores = 2★, `4+` errores = 1★), sumando hasta **12 estrellas** por sesión completa.
- **Registro automático de datos (`progreso_xr.gd`):** guarda cada sesión (completa o parcial) dentro de `user://` del visor (ruta interna `/data/data/com.crochetrv.aplicacion/files/`):
  - `progreso_crochet_rv.json`: récords de mejor tiempo por etapa, sesiones completadas y contador consecutivo de participante.
  - `historial_sesiones_crochet.json`: historial estructurado con fecha/hora, estado (`SI` / `PARCIAL`), tiempos, errores por tipo y desglose exacto en segundos de cada subpaso.
  - `resultados_crochet_rv.csv`: tabla lista para análisis estadístico en Excel/SPSS con columnas `participante`, `fecha_hora`, `completa`, `estrellas_totales`, `tiempo_total_s`, tiempos por etapa (`t_postura_s`, `t_nudo_s`, `t_cadeneta_s`, `t_punto_bajo_s`), errores por etapa y `pasos_detalle`.

---

## 7. Identidad visual (Branding) y empaquetado APK

- **Ícono propio de aplicación:** ilustración 3D de ovillo lila con ganchillo ergonómico sobre fondo oscuro (`#1E1A2B`), configurada en ícono principal (`192×192`), íconos adaptativos (`432×432` foreground/background) y splash de Android (`512×512`) dentro de `assets/branding/`.
- **APK instalable:** generado mediante Gradle (`arm64-v8a`, `com.crochetrv.aplicacion`, nombre visible **Crochet RV**) para ejecución autónoma en Meta Quest 3.
