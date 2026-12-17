# ⚔️ ASHES OF VAELORIA — Game Design Document (GDD)

> **Documento Maestro de Diseño** | Motor: **Godot 4.x** | Plataformas: **Android, iOS, PC (Multiplataforma)** | Orientación: **Horizontal (16:9 / Panorámico)** | Repositorio: `github.com/anuark22`

---

## 1. Visión General y Pilares del Juego

**Ashes of Vaeloria** es un **Action RPG Hack & Slash Pixel Art** de fantasía medieval oscura con elementos de **plataformeo y exploración vertical**. Combina el combate frenético, fluido y basado en sinergias de habilidades de *Hades*, la estética pixel art expresiva con *smear frames* (estelas de movimiento) e iluminación atmosférica de *Hyper Light Drifter* y *Katana Zero*, y la exploración de mazmorras con secretos y cooperación/variedad de clases de *Hammerwatch* / *Dead Cells*.

### Pilares de Diseño
1. **Combate Táctil y Expresivo:** Ataques con *hitstop*, *screen shake* sutil, *smear frames* en 8 direcciones (o 4/8 según perspectiva) y cancelación de animaciones mediante *dash* o salto.
2. **Sistema de 4 Habilidades + Ultimate por Combo/Furia:** Inspirado en *Hades*, cada héroe posee 3 habilidades activas + 1 **Definitiva (Ultimate)** que se carga mediante cadenas de combo y acumulación de daño, permitiendo liberarla en momentos críticos (algunas de impacto instantáneo devastador y otras de transformación/estado temporal).
3. **Exploración con Plataformeo y Secretos:** Aunque el combate principal ocurre en arenas/salas con profundidad (2.5D top-down isométrico/oblicuo o salas híbridas), los mapas incluyen **elevaciones, saltos entre plataformas, trampas de terreno y paredes ocultas/agrietadas** que esconden reliquias, oro y fragmentos de lore.
4. **Héroes con Alma y Tragedia:** 7 personajes jugables radicalmente distintos en silueta, estadísticas, animaciones y estilo de juego, unidos por un pasado marcado por la pérdida a manos del Rey Demonio.
5. **Mobile-First en Horizontal, Listo para PC:** UI ergonómica para pulgares en pantallas táctiles (joystick virtual izquierdo, 4 botones de habilidad + salto en arco derecho) y soporte nativo para teclado/ratón y mando en PC.

---

## 2. Dirección de Arte y Referencias Visuales

Basado en las referencias seleccionadas:
* **Resolución Base Pixel-Perfect:** `480x270` (escala entera perfecta a `1920x1080` x4 y `960x540` x2, ideal para móviles modernos en horizontal).
* **Perspectiva Híbrida:** Vista oblicua Top-Down 2.5D para arenas de combate (estilo *Hyper Light Drifter* / *Hammerwatch* / *Hades*) con **altura real (eje Z simulado)** para saltos, plataformas elevadas, abismos y muros destructibles, combinada con **transiciones o secciones de desplazamiento lateral/plataformeo** (estilo *Katana Zero*) en pasillos de conexión, muros de castillo y cinemáticas.
* **Animación y *Smear Frames*:**
  * Uso de *anticipation → smear (estela blanca/color elemental) → follow-through → recovery* en cada golpe.
  * **Animaciones obligatorias por cada héroe:**
    1. `idle` (respiración/postura única)
    2. `walk` (caminar táctico)
    3. `run` (correr con inclinación y partículas de polvo)
    4. `jump_start` / `jump_air` / `fall` / `land` (salto con sombra dinámica en el suelo)
    5. `dash` (esquiva con *afterimages* / fantasmas de color)
    6. `attack_combo_1`, `attack_combo_2`, `attack_combo_3` (cadena de 3 golpes con direcciones claras)
    7. `skill_1`, `skill_2`, `ultimate` (poses únicas y efectos visuales dedicados)
    8. `hurt` / `knockback`
    9. `death` / `victory_pose`
* **Iluminación y HUD:**
  * Luces 2D dinámicas (`PointLight2D`) en antorchas, armas encantadas, cristales y proyectiles.
  * HUD limpio estilo *Hades*: barra de vida y medidor de **Furia/Combo** abajo a la izquierda (o esquina superior izquierda en móvil para no estorbar al pulgar), íconos de habilidades en arco abajo a la derecha, y retratos pixel art expresivos en diálogos y cinemáticas.

---

## 3. Lore e Historia Principal: *La Caída de Vaeloria*

### El Mundo: Vaeloria
Durante siglos, el continente de **Vaeloria** prosperó bajo el **Pacto de los Siete Pilares**, una alianza entre órdenes de caballeros, círculos arcanos, clanes de la espesura y forjas enanas. Todo cambió la **Noche del Eclipse Carmesí**, cuando **Malakor, el Rey Demonio de la Ceniza**, rompió el Sello del Abismo bajo la Ciudadela de Obsidiana.

En menos de un año, la Marea Abisal consumió las fronteras. Los ejércitos reales cayeron, las ciudades fueron reducidas a cenizas o corrompidas por cristales viles, y la esperanza casi se extinguió.

### La Convocatoria de los Condenados
No fueron los reyes ni los ejércitos invictos quienes respondieron, sino **siete sobrevivientes rotos**, cada uno marcado por una tragedia personal provocada directa o indirectamente por Malakor y sus Generales. Reunidos en el último bastión —el **Santuario de la Llama Pálida**—, juraron descender hacia el corazón del reino corrompido para reclamar los fragmentos del Sello y acabar con el Rey Demonio... o morir en el intento.

---

## 4. Los 7 Héroes Jugables

### Escala de Estadísticas Base
* **HP (Vida):** 80 – 200
* **ATK (Daño Base):** 10 – 28
* **DEF (Armadura/Mitigación):** 5 – 25
* **VEL (Velocidad de Movimiento):** 120 – 220 px/s
* **CRIT (Prob. Crítico):** 5% – 25%
* **Carga ULT:** Combo hits o energía necesaria para activar la Definitiva.

---

### 1. Kaelen, el Caballero de la Ceniza *(Vanguardia / Espadachín)*
* **Trasfondo y Motivación:** Comandante de la Guardia Real de Oakhaven. Durante el asedio de su ciudad, su propio hermano menor fue poseído por un demonio menor y Kaelen se vio obligado a darle muerte para salvar a los civiles que huían. Carga la espada rota de su hermano reforjada con hierro meteórico. Busca redención y descanso para el alma de su familia.
* **Estilo Visual:** Armadura pesada agrietada color acero oscuro, capa roja desgarrada, espadón largo con ranuras incandescentes.
* **Estadísticas:** HP `160` | ATK `20` | DEF `18` | VEL `150` | CRIT `10%`
* **Sistema de 4 Habilidades:**
  1. **Ataque Básico — Tajo de Hierro (Combo 3 golpes):** Dos cortes amplios en arco + estocada pesada con empuje.
  2. **Habilidad 1 (Especial) — Quebrantacráneos:** Salto corto hacia adelante con impacto vertical que rompe escudos y aturde (`1.2s`) en área pequeña.
  3. **Habilidad 2 (Movilidad) — Embate del Bastión:** *Dash* con escudo de hombro que otorga invulnerabilidad breve y empuja enemigos.
  4. **Ultimate (25 Hits / 100 Furia) — Juicio de la Llama Pálida:** *Burst + Buff (6s)*. Clava su espadón en el suelo liberando una onda expansiva ígnea; durante 6 segundos sus ataques lanzan ondas de fuego cortante con +35% de daño.

---

### 2. Lyra, la Sombra del Cuervo *(Asesina / Pícara)*
* **Trasfondo y Motivación:** Huérfana criada por el Gremio de los Susurros en los bajos fondos de Solis. Cuando las legiones demoníacas masacraron a todo su gremio —la única familia que conoció— mientras protegían la ruta de escape de los niños de la ciudad, Lyra juró usar sus dagas únicamente para cazar a los generales de Malakor.
* **Estilo Visual:** Capucha gris azulada con bufanda larga que ondea en cada salto, dos dagas curvas con brillo violeta, silueta ágil y encorvada al correr.
* **Estadísticas:** HP `95` | ATK `16` | DEF `7` | VEL `210` | CRIT `25%`
* **Sistema de 4 Habilidades:**
  1. **Ataque Básico — Danza de Acero (Combo rápido 4 golpes):** Cortes veloces en cono estrecho con alta probabilidad de crítico.
  2. **Habilidad 1 (Especial) — Lluvia de Cuchillas:** Lanza 5 dagas en abanico que aplican *Sangrado* (daño en el tiempo).
  3. **Habilidad 2 (Movilidad) — Paso Sombrío:** Teletransporte corto detrás del enemigo más cercano (o en dirección del joystick), dejando un señuelo de humo.
  4. **Ultimate (35 Hits) — Eclipse de Mil Cortes:** *Ejecución Instantánea*. Se vuelve inalcanzable y realiza 8 cortes ultrarrápidos en área alrededor del objetivo marcado, priorizando críticos garantizados.

---

### 3. Seraphina, la Tejedora de Estrellas *(Maga Elemental / Control)*
* **Trasfondo y Motivación:** Aprendiz prodigio de la Torre Astral. Cuando los cultistas de Malakor sabotearon los cristales arcanos de la torre, su maestra se sacrificó encerrando la explosión mágica, dejando el brazo izquierdo de Seraphina cristalizado con energía estelar inestable. Lucha para evitar que la magia del mundo sea devorada por el Abismo.
* **Estilo Visual:** Túnica azul medianoche con detalles dorados, sombrero/diadema flotante, brazo izquierdo luminiscente azul cian y báculo de cristal.
* **Estadísticas:** HP `85` | ATK `24` | DEF `6` | VEL `165` | CRIT `12%`
* **Sistema de 4 Habilidades:**
  1. **Ataque Básico — Orbes Astrales:** Dispara proyectiles arcanos teledirigidos a media distancia (el 3er golpe explota en área pequeña).
  2. **Habilidad 1 (Especial) — Nova Glacial:** Invoca un círculo de hielo bajo los enemigos que explota tras `0.5s`, congelando y ralentizando (`50%`).
  3. **Habilidad 2 (Movilidad) — Parpadeo Etéreo:** *Dash* instantáneo que atraviesa obstáculos bajos y deja un rastro de estrellas que dañan al contacto.
  4. **Ultimate (20 Hits / Energía Arcana) — Tormenta del Firmamento:** *Canalización / Área (4s)*. Hace llover meteoritos arcanos en una gran zona alrededor de ella mientras puede desplazarse lentamente.

---

### 4. Thrain, el Martillo de la Forja *(Tanque / Juggernaut Enano)*
* **Trasfondo y Motivación:** Maestro herrero de las Minas de Khaz-Dûn. Los demonios esclavizaron a su clan para forjar armas abisales y derrumbaron las galerías profundas cuando Thrain lideró una revuelta. Único superviviente de su salón, forjó su martillo rúnico con el último yunque sagrado de su pueblo.
* **Estilo Visual:** Robusto, barba trenzada naranja con anillos de hierro, peto dorado-bronce, martillo gigante a dos manos con runas brillantes.
* **Estadísticas:** HP `200` | ATK `26` | DEF `25` | VEL `125` | CRIT `8%`
* **Sistema de 4 Habilidades:**
  1. **Ataque Básico — Golpe Sísmico (Combo 2 golpes lentos):** Barrido pesado + aplastamiento frontal con gran *knockback*.
  2. **Habilidad 1 (Especial) — Piel de Piedra + Provocar:** Genera un escudo equivalente al `25%` de su HP máximo y atrae a los enemigos cercanos.
  3. **Habilidad 2 (Movilidad) — Salto de Ariete:** Salto corto pesado que al caer crea una grieta que lanza por los aires a los enemigos.
  4. **Ultimate (18 Hits / Daño Recibido) — Furia del Volcán:** *Transformación (8s)*. Su martillo arde en magma; obtiene inmunidad al aturdimiento, +40% velocidad de ataque y cada golpe crea fisuras de lava.

---

### 5. Sylvan, el Guardián del Musgo *(Arquero / Cazador de Bestias)*
* **Trasfondo y Motivación:** Protector ancestral del Bosque Esmeralda. La corrupción abisal pudrió el Árbol Madre de su aldea, convirtiendo a sus compañeros elfos y animales en aberraciones. Sylvan tuvo que cazar a los suyos para darles paz. Carga un arco tallado en la última rama sana del Árbol Madre.
* **Estilo Visual:** Capa de hojas verdes y corteza, máscara de madera tallada (con ojos brillantes ámbar), arco largo luminoso y carcaj de flechas espectrales.
* **Estadísticas:** HP `105` | ATK `19` | DEF `9` | VEL `190` | CRIT `20%`
* **Sistema de 4 Habilidades:**
  1. **Ataque Básico — Disparo Ágil (Combo 3 flechas):** Permite moverse lentamente mientras dispara; la 3ra flecha perfora enemigos.
  2. **Habilidad 1 (Especial) — Raíces Atrapadoras:** Dispara una flecha al suelo que brota en enredaderas, inmovilizando enemigos en un radio durante `2s`.
  3. **Habilidad 2 (Movilidad) — Voltereta Evasiva:** *Dash* hacia atrás o lateral mientras dispara automáticamente una flecha rápida hacia el enemigo más cercano.
  4. **Ultimate (30 Hits) — Flecha del Sol Naciente:** *Disparo Cargado Perforante*. Lanza un haz espiritual gigante que atraviesa todo el mapa en línea recta, infligiendo daño masivo y curando a Sylvan un porcentaje del daño hecho.

---

### 6. Valeria, la Penitente de Sangre *(Berserker / Luchadora con Guadaña)*
* **Trasfondo y Motivación:** Ex-inquisidora de la Orden Alba. Descubrió que los altos prelados de su propia orden habían pactado en secreto con un Duque Demonio para mantener su poder. Al intentar denunciarlos, fue traicionada, marcada con runas malditas y arrojada a las fosas de ejecución. Sobrevivió alimentándose de la misma magia oscura que intentaron usar para matarla.
* **Estilo Visual:** Armadura gótica carmesí y negra, cabello blanco corto, guadaña enorme con cadena, aura de partículas rojas cuando tiene poca vida.
* **Estadísticas:** HP `135` | ATK `23` | DEF `11` | VEL `180` | CRIT `15%`
* **Sistema de 4 Habilidades:**
  1. **Ataque Básico — Segadora Carmesí (Combo 3 golpes):** Giros amplios de 270° con la guadaña (excelente control de masas).
  2. **Habilidad 1 (Especial) — Pacto de Sangre:** Sacrifica `10%` de su HP actual para potenciar su guadaña: sus próximos 4 ataques roban vida (`15%` del daño).
  3. **Habilidad 2 (Movilidad) — Gancho de Cadena:** Lanza la cadena de su guadaña hacia un enemigo o pared: si golpea enemigo se impulsa hacia él con un corte; si golpea muro, se desliza rápido.
  4. **Ultimate (25 Hits) — Cosecha del Abismo:** *Ejecución + Curación*. Realiza un torbellino gigante de guadañas espectrales durante `3s` que atrae enemigos y restaura HP por cada enemigo derrotado.

---

### 7. Eldrin, el Cronomante Errante *(Monje / Mago Marcial)*
* **Trasfondo y Motivación:** Monje del Monasterio del Reloj de Arena, custodios del flujo temporal. Cuando Malakor fracturó el tiempo en la Ciudadela, Eldrin quedó atrapado en un bucle viendo morir a sus hermanos cien veces antes de lograr escapar. Su cabello encaneció en una noche, pero domina fracciones del tiempo para golpear antes de que el enemigo parpadee.
* **Estilo Visual:** Túnica de monje púrpura/dorada, guanteletes con relojes de arena rúnicos, aura de ecos temporales dorados tras de sí.
* **Estadísticas:** HP `120` | ATK `18` | DEF `13` | VEL `200` | CRIT `18%`
* **Sistema de 4 Habilidades:**
  1. **Ataque Básico — Puños del Eco (Combo 4 golpes):** Golpes cuerpo a cuerpo muy rápidos que dejan un "eco" que repite el último golpe `0.3s` después.
  2. **Habilidad 1 (Especial) — Distorsión Temporal:** Crea una burbuja de tiempo lento (`-60%` velocidad de enemigos y proyectiles enemigos) durante `3s`.
  3. **Habilidad 2 (Movilidad) — Retroceso / Dash Temporal:** *Dash* con 2 cargas que además limpia efectos negativos leves.
  4. **Ultimate (30 Hits) — Paradoja Infinita:** *Detención Temporal (3.5s)*. Congela por completo a todos los enemigos (no jefes al 100%, jefes al 85% ralentizados) y acumula todo el daño que Eldrin inflige en una marca que detona al terminar el tiempo.

---

## 5. Mecánicas de Juego: Combate, Plataformeo y Secretos

### A. Sistema de Ultimate (Estilo Hades + Combo)
* **Medidor de Furia / Combo:** Cada golpe conectado suma al contador de combo (`x1, x2, ...`) y llena la barra de Ultimate (`0% → 100%`).
* **Decaimiento:** Si pasan `4 segundos` sin golpear ni recibir daño, el combo se reinicia, pero la barra de Ultimate **no baja** (para no frustrar en exploración o plataformas).
* **Bendiciones / Reliquias de Run:** Al limpiar salas o abrir cofres ocultos, el jugador elige 1 de 3 mejoras temporales (ej. *"Tus habilidades aplican Quemadura"*, *"Tu Dash deja una trampa explosiva"*, *"Ultimate recarga 30% más rápido"*).

### B. Integración de Plataformeo y Perspectiva
* **Salto Activo (`Jump`):** Los personajes pueden saltar en cualquier momento. El salto permite:
  * Esquivar ondas de choque terrestres de jefes.
  * Alcanzar **plataformas elevadas** donde hay arqueros enemigos o cofres.
  * Cruzar fosos de lava/abismo en salas de conexión.
* **Salas de Transición Lateral (2D Side-Scroll):** Entre ciertas zonas (por ejemplo, escalando las murallas del Castillo o cruzando un puente colgante), la cámara se bloquea brevemente en perspectiva lateral pura para un segmento corto de plataformeo ágil con trampas y enemigos aéreos.

### C. Paredes Ocultas y Secretos
* **Detección Visual Sutil:** Grietas tenues en la pared, ladrillos ligeramente descoloridos, antorchas apagadas o corriente de aire (partículas) que salen de un muro.
* **Activación:** Golpear la pared con un ataque pesado/habilidad o usar una bomba/dash rompe el muro revelando una **Cámara Secreta**.
* **Recompensas de Paredes Ocultas:**
  * **Reliquias Legendarias** (mejoras pasivas fuertes).
  * **Fragmentos de Lore** (pergaminos que cuentan la historia de Vaeloria y el pasado de los héroes).
  * **Altares de Curación o Herrería** (mejora inmediata de arma para esa partida).
  * **Cofres de Oro / Almas** (moneda para desbloquear mejoras permanentes y aspectos).

---

## 6. Niveles de Dificultad

| Nivel | Nombre | Modificadores de Enemigos | Mecánicas Extra | Recompensa |
| :--- | :--- | :--- | :--- | :--- |
| **1** | **Aprendiz (Historia)** | HP `80%`, Daño `75%`, IA estándar | Pistas visuales claras en paredes ocultas; 1 reanimación por mapa | `1.0x` Almas/Oro |
| **2** | **Guerrero (Estándar)** | HP `100%`, Daño `100%`, IA completa | Experiencia balanceada original | `1.25x` Almas/Oro |
| **3** | **Veterano (Pesadilla)** | HP `140%`, Daño `135%`, +15% Vel. Ataque | Jefes ganan un patrón de ataque extra en Fase 2 | `1.6x` Almas/Oro + Drop raro |
| **4** | **Abismo (Malakor)** | HP `200%`, Daño `175%`, Enemigos Élite frecuentes | Trampas activas constantes, sin curación automática entre salas | `2.2x` Almas/Oro + Títulos y Skins |

---

## 7. Estructura de Mapas y Fase 1 (Primeros 3 Mapas)

El juego completo constará de 6 Biomas hasta llegar al Trono de Malakor. Para la **Fase 1 de Producción**, nos enfocaremos en los **primeros 3 mapas**, su cinemática introductoria y el gameplay base completo.

### Mapa 1: Las Ruinas de Oakhaven *(Bosque y Aldea Quemada)*
* **Ambiente:** Tonos verdes oscuros, brasas flotantes, casas medievales destruidas, iluminación cálida de incendios y luna fría.
* **Cinemática de Intro:** Breve secuencia en pixel art con retratos y texto: el Eclipse Carmesí, la caída de la ciudad y la llegada del héroe elegido al portal de entrada.
* **Estructura:** 5 salas de combate + 1 sala de plataformeo (puente roto) + 2 paredes ocultas + Sala del Jefe.
* **Enemigos:** Trasgos Saqueadores (melee rápido), Esqueletos Arqueros (rango), Lobos Corrompidos (embestida).
* **Jefe — Vorlag, el Carnicero de Ceniza:** Ogros/Demonio menor con hacha gigante.
  * *Fase 1:* Golpes en arco + salto sísmico (esquivable saltando o con dash).
  * *Fase 2 (<50% HP):* Gira como torbellino persiguiendo al jugador y lanza llamas.

### Mapa 2: Las Catacumbas del Eco *(Mazmorra Subterránea)*
* **Ambiente:** Piedra húmeda azulada/grisácea, antorchas verdes espectrales, fosos con pinchos, plataformas flotantes sobre abismos.
* **Cinemática de Transición:** El héroe desciende por una escalera en espiral tras derrotar a Vorlag; descubre un mural antiguo del Pacto de los Siete Pilares.
* **Estructura:** 6 salas (incluye plataformas móviles y trampas de dardos) + 3 paredes ocultas (una con Altar de Reliquia).
* **Enemigos:** Necrófagos (envenenan), Magos Cultistas (teletransporte + orbes), Gárgolas de Piedra (despiertan al acercarse).
* **Jefe — El Nigromante Vaelen:** Flota sobre la arena, invoca esqueletos y dispara rayos en cruz.
  * *Mecánica clave:* Hay que saltar ondas oscuras en el suelo y destruir sus 3 cristales de escudo cuando se vuelve invulnerable.

### Mapa 3: El Bastión de Hierro *(Fortaleza Asediada / Murallas)*
* **Ambiente:** Arquitectura gótica medieval, lluvia intensa (partículas), relámpagos que iluminan el fondo con paralaje de torres lejanas, puentes elevados.
* **Cinemática:** Llegada a la puerta del Bastión; el General Demoníaco observa desde lo alto de la torre antes de saltar a la arena.
* **Estructura:** 7 salas con fuerte componente vertical (escalar torres con saltos y plataformas, secciones de desplazamiento lateral en murallas) + 3 paredes ocultas.
* **Enemigos:** Caballeros Caídos (escudo frontal, requiere atacar por la espalda o habilidad rompe-escudos), Ballesteros de Élite, Diablillos Explosivos.
* **Jefe — General Ignis, Mano de Malakor:** Caballero demoníaco de tamaño mediano-grande, muy rápido, con espada y lanza de fuego.
  * *Fase 1:* Duelos rápidos de estocadas y cortes.
  * *Fase 2:* Invoca lluvia de lanzas de fuego desde el cielo y carga en línea recta dejando estela ardiente.

---

## 8. Controles y UX Multiplataforma (Mobile Horizontal + PC)

### Mobile (Android / iOS - Pantalla Horizontal)
* **Lado Izquierdo:** Joystick virtual dinámico (aparece donde toca el pulgar izquierdo o fijo con zona muerta configurable).
* **Lado Derecho (Disposición en Arco Ergonómico):**
  * Botón Grande Principal: **Ataque Básico** (mantener o tocar rápido para combo).
  * 3 Botones alrededor en arco: **Habilidad 1**, **Dash/Movilidad**, **Salto**.
  * Botón Brillante Superior Derecho (cuando está al 100%): **ULTIMATE** (con efecto visual de pulso cuando está lista).
* **Auto-Aim Sutil (Opcional en Ajustes):** Para ataques a distancia en móvil, ligera asistencia hacia el enemigo más cercano en la dirección del joystick.

### PC (Teclado + Ratón / Gamepad)
* **Movimiento:** `WASD` o Stick Izquierdo.
* **Salto:** `Espacio` / `A` (Xbox) / `X` (PS).
* **Ataque Básico:** `Click Izq` o `J` / `X` (Xbox).
* **Habilidad 1:** `Click Der` o `K` / `Y` (Xbox).
* **Dash:** `Shift` o `L` / `B` (Xbox).
* **Ultimate:** `Q` o `R` / `RB` o `RT`.

---

## 9. Arquitectura Técnica en Godot 4.x

```text
hashSlashGame/
├── docs/                       # GDD, Lore, Backlog, Diagramas
├── assets/
│   ├── sprites/
│   │   ├── heroes/             # 7 carpetas, una por héroe (sprite sheets + animaciones)
│   │   ├── enemies/            # Monstruos comunes, élites y jefes
│   │   ├── tilesets/           # Biomas (Oakhaven, Catacumbas, Bastión)
│   │   ├── vfx/                # Smears, explosiones, partículas, luces
│   │   └── ui/                 # Retratos, iconos de habilidades, marcos pixel art
│   ├── audio/
│   │   ├── sfx/                # Golpes, espadas, pasos, UI
│   │   └── music/              # Temas por mapa y jefes
│   └── fonts/                  # Fuentes pixel art legibles en móvil
├── scenes/
│   ├── core/                   # Main, GameManager, SceneTransition, AudioManager
│   ├── player/                 # BaseHero.tscn + 7 escenas heredadas por héroe
│   ├── enemies/                # BaseEnemy.tscn, BossBase.tscn
│   ├── maps/                   # Map1_Oakhaven, Map2_Catacombs, Map3_Bastion
│   ├── interactables/          # HiddenWall.tscn, Chest.tscn, LoreScroll.tscn
│   └── ui/                     # HUD.tscn, TouchControls.tscn, PauseMenu.tscn, HeroSelect.tscn
├── scripts/
│   ├── components/             # HealthComponent, HitboxComponent, HurtboxComponent, ComboSystem
│   ├── resources/              # HeroStats.gd (Resource), SkillData.gd, DifficultyConfig.gd
│   └── state_machine/          # StateMachine.gd (Idle, Move, Jump, Attack, Dash, Hurt, Dead)
└── project.godot
```

---

## 10. Roadmap de Producción por Fases

* **Fase 0 — Cimientos & Repositorio (Actual):** Estructura del proyecto, GDD completo, Backlog, README profesional y configuración inicial de Godot 4 + GitHub (`anuark22`).
* **Fase 1 — Vertical Slice (Primeros 3 Mapas + Core Gameplay):**
  * Sistema de movimiento 2.5D + salto + máquina de estados.
  * Sistema de 4 habilidades + Medidor de Combo/Ultimate.
  * Controles táctiles móviles + teclado/mando.
  * Primeros 2 héroes jugables completos (ej. **Kaelen** y **Lyra**) para probar contraste melee pesado vs asesina ágil.
  * Mapas 1, 2 y 3 con paredes ocultas, cinemática intro y sus 3 Jefes.
* **Fase 2 — Elenco Completo & Progresión:**
  * Implementación de los 5 héroes restantes (Seraphina, Thrain, Sylvan, Valeria, Eldrin).
  * Sistema de Bendiciones/Reliquias en partida y tienda de mejoras permanentes en el Santuario.
  * Niveles de dificultad (Aprendiz a Abismo).
* **Fase 3 — Biomas Finales, Pulido & Exportación:**
  * Mapas 4, 5 y 6 (Ciudadela de Obsidiana y Trono de Malakor).
  * Optimización de rendimiento móvil (60 FPS estables), exportación Android (`.apk`/`.aab`), iOS y PC.
