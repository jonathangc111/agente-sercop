# Agente SERCOP

Un agente de Claude que revisa por ti las **Necesidades de Contratación (ínfimas cuantías)** del portal de compras públicas del Ecuador (SERCOP). Te dice cuáles te convienen según las reglas de tu negocio, lee sus especificaciones técnicas y deja todo en tu panel privado dentro de Claude.

No usa servidores ni programas aparte: funciona dentro de Claude de escritorio, con tu propia cuenta. Tus datos se quedan en tu cuenta y nadie más los ve.

📄 **[Descarga el manual rápido en PDF](Manual-Agente-SERCOP.pdf)** (2 páginas).

## Qué hace

- **Busca** tus palabras (por ejemplo «alcohol», «detergente») en las ínfimas cuantías vigentes y deja lo nuevo en tu **bandeja**.
- **Trae el detalle** de cada proceso: ítems, cantidades, forma de pago y documentos anexos.
- **Lee siempre las especificaciones técnicas** antes de decirte que algo te aplica o tiene duda. Si el portal dice una cosa y el archivo otra, vale el archivo.
- **Da un veredicto** según tus reglas del negocio: *te aplica*, *tiene una duda* o *no te aplica*, con el motivo.
- **Lee las especificaciones técnicas** de los que te interesan y rehace su veredicto con esa información.
- **Revisa solo** en el horario que elijas (desde cada 15 minutos) y te avisa cuando algo te aplica.
- **Aprende tu criterio**: cuando marcas «Me interesa» o «Descartar», te propone lecciones que tú apruebas.
- **Varios negocios**: si manejas varias empresas, cada una tiene sus propias palabras, reglas y bandeja, sin mezclarse, con una sola revisión automática.

## Qué necesitas

- Una cuenta de Claude con plan **Pro o Max**.
- **Claude de escritorio** (Windows o Mac) instalado, con tu sesión iniciada. Se descarga en https://claude.ai/download.

> ⚠️ **La cuenta gratuita (Free) de Claude no sirve.** El agente usa la pestaña Code de Claude de escritorio, que es solo para planes de pago, y sus revisiones consumen más de lo que permite el plan gratuito. Con el plan **Pro** basta; consulta su precio en https://claude.ai/upgrade.

## Instalarlo (unos 10 minutos)

1. En esta página, pulsa el botón verde **Code** y luego **Download ZIP**. No necesitas cuenta de GitHub.
2. Descomprime el ZIP en una carpeta que no vayas a mover ni borrar, por ejemplo `Documentos\AgenteSercop`.
3. **Si te compartieron plantillas** de tu empresa (archivos `.json`, uno por negocio), cópialas dentro de la subcarpeta `plantillas`.
4. Abre **Claude de escritorio**, ve a la pestaña **Code** y elige esa carpeta como carpeta de trabajo.
5. Escribe: **instálame**

El agente te explicará lo que va a hacer y te pedirá tu visto bueno. Luego:

- te preguntará cuántos negocios quieres seguir y, para cada uno, si usas una plantilla o prefieres contarle qué vende para armar sus palabras y reglas;
- creará tu panel privado **«Mi panel SERCOP»** y te dará su enlace;
- programará la revisión automática;
- te ofrecerá hacer la primera búsqueda.

Durante la instalación, Claude te pedirá permiso para algunas acciones (crear el panel, programar la tarea, consultar el portal). Acéptalas: son las que el agente necesita para funcionar.

## Usarlo

- **Tu panel** tiene cuatro pestañas:
  - **Bandeja:** los procesos encontrados, ordenados por fecha límite. Ahí los marcas con «Me interesa» o «Descartar».
  - **Mis palabras:** lo que busca.
  - **Reglas del negocio:** tu criterio y las lecciones que tu agente aprendió.
  - **Revisión:** días, horario, frecuencia y modelo.
- **Si tienes varios negocios**, los eliges arriba, en la franja azul: cada uno tiene su bandeja, sus palabras y sus reglas. Para agregar uno, ve a **Reglas del negocio → Tus negocios**.
- **Al marcar «Me interesa»**, tu agente lee las especificaciones técnicas de ese proceso en la próxima revisión.
- **Puedes pedirle cosas en la carpeta**, en Claude, por ejemplo:
  - «busca alcohol en el SERCOP»
  - «lee los anexos de NIC-…»
  - «¿qué procesos me aplican?»

## Bueno saber

- La revisión automática funciona **mientras Claude de escritorio está abierto y el equipo encendido**. Si estaba cerrado a la hora de una revisión, la hace al abrirlo.
- Cada revisión y cada lectura de especificaciones **consume de tu plan de Claude**. Si revisas muy seguido, usa el modelo Sonnet en la pestaña Revisión.
- **Si la revisión automática se queda esperando permiso**, abre la tarea «Revisión SERCOP» en la sección de tareas programadas de Claude y permítele trabajar sola.
- El agente **solo consulta** el portal: nunca envía proformas ni formularios.

## Actualizarlo

Cuando haya una versión nueva, verás un aviso amarillo en tu panel. Abre la carpeta en Claude (pestaña Code) y escribe: **actualízate**

Tus palabras, reglas, bandeja y marcas no se pierden. Las novedades de cada versión están en [NOVEDADES.md](NOVEDADES.md).
