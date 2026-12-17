# 📋 Ashes of Vaeloria — Backlog de Producción y Pendientes

Este archivo registra todas las tareas pendientes divididas por fases para mantener el foco y no perder ningún detalle del GDD.

---

## 🔧 Fase 0: Setup del Proyecto y Repositorio
- [x] Crear Game Design Document (`docs/GDD.md`)
- [x] Crear Backlog de tareas (`docs/TODO_BACKLOG.md`)
- [x] Crear `README.md` profesional para GitHub (`anuark22`)
- [x] Inicializar proyecto en **Godot 4.x** (`project.godot`) con resolución base `480x270` (Viewport/CanvasItems scaling, `Nearest` texture filter para pixel art nítido)
- [x] Configurar `.gitignore` para Godot 4 (ignorar `.godot/`, builds de exportación, etc.)
- [x] Inicializar repositorio Git y conectar con `https://github.com/anuark22/hashSlashGame` (o el nombre final del repo)

---

## 🎮 Fase 1: Core Gameplay & Vertical Slice (Primeros 3 Mapas)

### 1.1 Sistemas Centrales (Scripts & Componentes)
- [ ] `StateMachine.gd` genérica (estados: `Idle`, `Walk`, `Run`, `Jump`, `Fall`, `Dash`, `Attack1/2/3`, `Skill1`, `Ultimate`, `Hurt`, `Dead`)
- [ ] Sistema de **Salto 2.5D** (eje Z simulado con sombra proyectada en el suelo y colisión por altura)
- [ ] `HealthComponent`, `HitboxComponent`, `HurtboxComponent` con *hitstop*, *knockback* y *i-frames*
- [ ] `ComboSystem.gd`: contador de combo con decaimiento a los `4s` y carga de barra de **Ultimate (0–100%)**
- [ ] `HeroStats.gd` y `SkillData.gd` como `Resource` de Godot para configurar héroes y habilidades sin duplicar código
- [ ] Sistema de **Controles Híbridos**:
  - [ ] Joystick virtual + botones en arco para pantalla táctil horizontal
  - [ ] Mapeo completo de teclado/ratón y Gamepad (PC)
- [ ] `HiddenWall.gd`: paredes agrietadas/ocultas destructibles que revelan cámaras secretas con cofres o pergaminos de lore

### 1.2 Héroes Iniciales (Vertical Slice)
- [ ] **Kaelen (Caballero de la Ceniza):** Sprites + 9 estados de animación + *smear frames* + 4 habilidades
- [ ] **Lyra (Sombra del Cuervo):** Sprites + 9 estados de animación + *smear frames* + 4 habilidades
- [ ] Pantalla de **Selección de Héroe** con estadísticas visibles, vista previa animada y resumen de historia

### 1.3 Cinemáticas, UI & HUD
- [ ] **HUD en partida:** Barra de HP, barra de Furia/Ultimate, íconos de 4 habilidades con cooldown, contador de combo y minimapa/progreso de sala
- [ ] **Sistema de Diálogos y Cinemáticas:** Retratos pixel art + texto tipo máquina de escribir + transiciones de cámara
- [ ] **Cinemática Intro:** El Eclipse Carmesí y la llegada al primer mapa

### 1.4 Primeros 3 Mapas, Enemigos y Jefes
- [ ] **Mapa 1 — Ruinas de Oakhaven:** Tileset, iluminación de fuego/luna, 5 salas + 1 puente plataformeo + 2 paredes ocultas
  - [ ] Enemigos: Trasgo Saqueador, Esqueleto Arquero, Lobo Corrompido
  - [ ] Jefe 1: **Vorlag, el Carnicero de Ceniza** (2 fases)
- [ ] **Mapa 2 — Catacumbas del Eco:** Tileset subterráneo, antorchas verdes, plataformas sobre abismos, 3 paredes ocultas
  - [ ] Enemigos: Necrófago, Mago Cultista, Gárgola de Piedra
  - [ ] Jefe 2: **El Nigromante Vaelen** (escudo de 3 cristales + invocaciones)
- [ ] **Mapa 3 — El Bastión de Hierro:** Tileset fortaleza bajo lluvia, paralaje de torres, secciones verticales/plataformeo, 3 paredes ocultas
  - [ ] Enemigos: Caballero Caído con escudo, Ballestero de Élite, Diablillo Explosivo
  - [ ] Jefe 3: **General Ignis, Mano de Malakor** (duelo rápido + lluvia de lanzas)

---

## 🛡️ Fase 2: Elenco Completo (5 Héroes Restantes) & Progresión
- [ ] **Seraphina (Tejedora de Estrellas):** Sprites, animaciones y 4 habilidades arcanas
- [ ] **Thrain (Martillo de la Forja):** Sprites, animaciones y 4 habilidades de tanque/magma
- [ ] **Sylvan (Guardián del Musgo):** Sprites, animaciones y 4 habilidades de arco/raíces
- [ ] **Valeria (Penitente de Sangre):** Sprites, animaciones y 4 habilidades de guadaña/robo de vida
- [ ] **Eldrin (Cronomante Errante):** Sprites, animaciones y 4 habilidades temporales
- [ ] Sistema de **Reliquias/Bendiciones** durante la run (elección de 1 entre 3)
- [ ] **Niveles de Dificultad:** Implementar escalado para *Aprendiz*, *Guerrero*, *Veterano* y *Abismo*
- [ ] **Santuario Hub:** Área segura inicial para hablar con los héroes, ver fragmentos de lore desbloqueados y mejorar estadísticas permanentes

---

## 🔥 Fase 3: Biomas Finales, Pulido y Multiplataforma
- [ ] Mapas 4, 5 y 6 hasta el Trono de **Malakor, el Rey Demonio de la Ceniza**
- [ ] Música original/libre de derechos por bioma + SFX completos de combate
- [ ] Optimización de rendimiento móvil (Object Pooling para proyectiles, partículas y números de daño)
- [ ] Exportación y pruebas en **Android (APK/AAB)**, **iOS** y **PC (Windows/Linux)**
