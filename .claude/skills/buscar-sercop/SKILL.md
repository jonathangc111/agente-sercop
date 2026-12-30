---
name: buscar-sercop
description: Busca en el portal del SERCOP (Ecuador) las Necesidades de Contratación (ínfimas cuantías) vigentes que coinciden con las palabras del usuario o con una palabra que pida, y deja lo nuevo en la bandeja de su panel. Usar cuando el usuario pida buscar, revisar o ver qué hay nuevo en el SERCOP, compras públicas o ínfimas cuantías.
---

# Buscar necesidades de contratación y llenar la bandeja

## 1. Qué palabras buscar

- Si el usuario da una palabra o producto, busca esa (búsqueda puntual).
- Si no, lee los negocios (`db_list negocios`) y las palabras (`db_list palabras`) y busca las que tengan `activa: true`, **de todos los negocios** (revisión completa). Cada palabra dice en `negocio` a qué negocio pertenece (si le falta, es `principal`).
- En una búsqueda puntual con varios negocios, pregunta para cuál es (o úsalo si el usuario lo nombró).
- Si la misma palabra (sin tildes y sin distinguir mayúsculas) está en varios negocios, búscala **una sola vez** y anota la coincidencia para todos esos negocios.
- **Quita siempre las tildes antes de enviar** (`jabón` → `jabon`). Verificado el 2026-12-11: el portal devuelve 0 resultados para cualquier texto con tilde; sin tilde sí encuentra también los textos acentuados. Si al quitar tildes dos palabras quedan iguales, búscala una sola vez (y anota ambas como coincidencia).
- Respeta los espacios del final (`gel  `). El portal exige **mínimo 5 caracteres**; si la palabra es más corta, avisa al usuario y sugiérele completarla con espacios.

## 2. Consultar el portal

Una consulta por palabra, **una tras otra** (nunca en paralelo), con ~1,5 s de pausa entre ellas. No requiere cookie ni sesión. En Windows usa `curl.exe` (en PowerShell `curl` a secas es otro comando); en Mac o Linux, `curl`:

```
curl.exe -s -m 60 -A "Mozilla/5.0" "https://www.compraspublicas.gob.ec/ProcesoContratacion/compras/NCO/NCORetornaRegistros.cpe?lot=1" --data-urlencode "sSearch=PALABRA" --data-urlencode "sSearch_5=En Curso" -d "iDisplayStart=0&iDisplayLength=100&iSortCol_0=2&sSortDir_0=desc&iSortingCols=1" -o "datos/busqueda-PALABRA.json"
```

- Reemplaza `PALABRA` en ambos sitios (en el nombre del archivo, sin espacios).
- Crea la carpeta `datos/` si no existe (es caché temporal).
- Si `iTotalDisplayRecords` es mayor que las filas recibidas, pide la siguiente página con `iDisplayStart=100`, etc.

## 3. Leer la respuesta

JSON con `iTotalDisplayRecords` y un arreglo `data`. Los textos vienen con tildes escapadas (`Ó` = Ó, `Ñ` = Ñ): guárdalos y muéstralos decodificados. Campos por registro:

| Campo del portal | Significado |
|---|---|
| `codigo_contratacion` | Código de necesidad (ej. `NIC-1760004650001-2026-01463`) |
| `objeto_contratacion` | Qué se compra |
| `razon_social` | Entidad que compra |
| `provincia`, `canton` | Ubicación (`provincia` ya viene como "PROVINCIA - CANTÓN") |
| `fecha_publicacion` | Publicado (`AAAA-MM-DD HH:MM:SS`, hora de Ecuador) |
| `fecha_limite_propuesta` | Hasta cuándo se recibe la proforma |
| `funcionario_encargado`, `email_encargado`, `telefono_encargado` | Contacto en la entidad |
| `url` | HTML `<a href=../NCO/NCORegistroDetalle.cpe?&id=...&op=0>`. El enlace completo es `https://www.compraspublicas.gob.ec/ProcesoContratacion/compras/NCO/NCORegistroDetalle.cpe?&id=...&op=0` |

El portal busca la palabra también dentro de los ítems del proceso, así que el objeto puede no contenerla (ej. "Adquisición de medicamentos" al buscar `solucion`). Es normal; no lo descartes por eso.

## 4. Filtrar

1. Descarta los que tengan `fecha_limite_propuesta` ya vencida (hay registros "En Curso" de años anteriores).
2. Une duplicados por `codigo_contratacion`, anotando todas las palabras con las que coincidió y, por cada palabra, su negocio. Así sabes **a qué negocios pertenece** cada proceso.

## 5. Guardar en la bandeja del panel

(En una búsqueda puntual de una palabra que no está en el panel, pregunta antes si quiere guardar los resultados en su bandeja y en qué negocio.)

Lo común del proceso va arriba; lo de cada negocio va en `porNegocio.<id del negocio>` (ver la tabla de `CLAUDE.md`). Al escribir `porNegocio`, escribe **el mapa completo**: copia las entradas que ya tenía y agrega o cambia solo la tuya, con el `ifVersion` del documento. Así nunca borras lo de otro negocio.

1. Lee la bandeja actual con `db_list` (colección `bandeja`, `limit` 1000; sigue `nextCursor` si hay más) para saber qué códigos ya existen y su `version`.
2. **Proceso nuevo** (el código no existe): `set` en `bandeja/<codigo>` con
   ```
   {codigo, objeto, entidad, provincia, canton, publicado, limite, enlace,
    contacto: {nombre, email, telefono}, detectado: <ahora ISO>,
    porNegocio: {<negocio>: {palabras: [...], estado: "nueva"}, …}}
   ```
   (`publicado` y `limite` tal cual los da el portal; una entrada en `porNegocio` por cada negocio cuyas palabras coincidieron, con el texto de sus palabras del panel).
3. **Nunca borres procesos de la bandeja**, tampoco los que no aplican ni los vencidos: su código guardado es lo que evita traer su detalle y analizarlos otra vez en cada búsqueda. Si el usuario activó `ocultarNoAplica` en un negocio, el panel solo los esconde.
   **Proceso que ya existe:** no vuelvas a traer su detalle. Por cada negocio con el que coincidió:
   - si ya tiene su entrada en `porNegocio`, solo une las `palabras` nuevas;
   - si no la tiene (el proceso es nuevo **para ese negocio**), agrégale `{palabras: [...], estado: "nueva"}`: luego se analiza para ese negocio.

   Hazlo con un `update` de `porNegocio` completo y su `ifVersion`. **Nunca toques `estado`** de una entrada que ya existe: lo decide el usuario.
4. Escribe en lotes de hasta 50 operaciones, un `db_write` a la vez y ~2 s entre lotes.
5. **Detalle de los nuevos:** para cada proceso nuevo, sigue la parte 1 de `detalle-sercop` (el detalle), una sola vez por proceso. Luego sigue `analizar-sercop` (pasos 1 a 4) con cada entrada de `porNegocio` que no tenga veredicto: criba con el portal, **lectura obligatoria de las especificaciones** de todo lo que no sea un descarte claro (parte 2 de `detalle-sercop`) y solo entonces el veredicto. Vale igual en una búsqueda pedida en el chat y en la revisión automática.
6. En una revisión completa, termina con `merge` en `ajustes/estado`: `{ultimaRevision: <ahora ISO>, resumen: "N nuevas · M palabras revisadas"}` (usa `ifVersion` si el documento ya existe).

## 6. Contarle al usuario

Breve, en lenguaje de negocio. Si tiene varios negocios, **separa el reporte por negocio** (con su nombre) y no mezcles procesos de uno con otro:
- Cuántos procesos **nuevos** entraron a su bandeja y cuántos vencen en menos de 24 horas (⚠).
- Cuántos le aplican, cuántos tienen duda y cuántos no. Si el negocio tiene `ocultarNoAplica` activo, no detalles los que no aplican: di solo «N no te aplican y quedaron ocultos».
- Los que le aplican, por urgencia, en una tabla corta: fecha límite, objeto resumido, entidad, lo suyo y unidades.
- Las preguntas de los que tienen duda.
- El enlace a su panel para revisarlos, marcarlos como "Me interesa" o descartarlos.

## 7. Revisión automática (tarea programada)

Cuando corres como revisión automática (lanzada por la tarea programada «Revisión SERCOP»), nadie te está mirando:

- **Al empezar**, haz `merge` en `ajustes/estado` con `{enCurso: <ahora ISO>}`: el panel muestra «Revisando…».
- Haz una **revisión completa**: todas las palabras activas de todos los negocios, el detalle de los procesos nuevos, sus especificaciones y su veredicto (`analizar-sercop`).
- **Especificaciones técnicas (obligatorio):** lee los adjuntos de **todos** los procesos vigentes que los necesiten, sin un máximo por revisión. Necesitan lectura los que tienen adjuntos y les falta `anexosLeidos` o su campo `items`, y además cumplen algo de esto, en este orden:
  1. el usuario los marcó `estado: "aplicar"` o `"interesa"` en algún negocio (primero los de «aplicar»), aunque el veredicto sea `no_aplica`;
  2. en algún negocio donde no estén descartados, la criba de `analizar-sercop` (paso 2) dice que hay que leerlos, o su veredicto es `aplica` o `duda`.

  Dentro de cada grupo, del que vence antes al que vence después. Para cada uno, sigue la parte 2 de `detalle-sercop` y enseguida da o **rehaz su veredicto en cada negocio del proceso**, y guárdalo antes de pasar al siguiente: así no se pierde nada si la revisión se corta. `ajustes/revision.leerAnexos` ya no se usa.
- **Si no alcanza el tiempo:** a los 45 minutos de haber empezado, no abras otro proceso. A los que queden sin leer y sin veredicto guárdales `duda` con `pendiente: true`, `conEspecificaciones: false` y el motivo «Falta leer las especificaciones: queda para la próxima revisión». El panel los muestra como «Por confirmar» y la próxima revisión **empieza por ellos**. Di cuántos son en `resumen`.
- **Aprender:** después del veredicto y los anexos, sigue el skill `aprender-sercop` (pasos 1 a 4) si hay marcas nuevas del usuario (cada negocio aprende por separado).
- **Precios sugeridos:** después, sigue el skill `sugerir-precios` (pasos 1 a 3) en los negocios donde el usuario ya puso precios.
- **Quién ganó (solo en la primera revisión del día):** si `ajustes/estado.ultimaRevision`, tal como estaba antes de empezar, no es de hoy, sigue el skill `ganador-sercop`. Son pocos llamados; si no toca nada, no lo menciones. Si salió algún ganador, agrega al resumen «· N con precio de cierre».
- **Consultas Históricas (en cada revisión, al final):** si la colección `historicas` tiene listas, sigue la parte «Consultas Históricas» del skill `ganador-sercop`, una sola vuelta. Si no hay nada pendiente, no lo menciones; si consultaste alguna, agrega al resumen «· N históricas consultadas, faltan M».
- No hagas preguntas ni esperes respuestas. Ante una duda, el veredicto es `duda` con su `pregunta`: el usuario la verá en el panel.
- Las rutas son absolutas: la caché está en la subcarpeta `datos` de la carpeta del agente (la que contiene `CLAUDE.md`; la tarea te dice cuál es).
- **Versión nueva (una vez al día como máximo):** si `ajustes/agente.revisado` no es de hoy, descarga `https://raw.githubusercontent.com/jonathangc111/agente-sercop/main/VERSION` (con `curl`, `-s -m 30`). Si responde un número de versión mayor que el del archivo `VERSION` local, haz `merge` en `ajustes/agente` con `{version: <local>, nueva: <remota>, revisado: <ahora ISO>}`; si no, con `{version: <local>, nueva: {"__delete__": true}, revisado: <ahora ISO>}`. Si la descarga falla, no hagas nada: no es un error de la revisión. **Nunca instales la versión nueva tú mismo**: solo se avisa.
- Al terminar, haz `merge` en `ajustes/estado` con `{ultimaRevision, resumen, enCurso: {"__delete__": true}}`, donde `resumen` es por ejemplo «3 nuevas · 1 te aplica · 1 duda · 2 especificaciones leídas · 0 por confirmar · 1 lección por revisar». Con varios negocios, agrega a quién («1 te aplica en Negocio 2»). Si algo falló (el portal no respondió, no se pudo escribir), anótalo en `resumen` igual, empezando por «⚠».
- Termina con un resumen corto. Si entró al menos un proceso nuevo que le aplica o con duda **con sus especificaciones ya leídas** (o sin adjuntos), empieza el resumen con una línea `AVISO: …` lista para notificar, por ejemplo «AVISO: SERCOP: 1 te aplica (Hospital X, 40 gal alcohol, vence mañana 10:00)». Con varios negocios, nombra el negocio («AVISO: SERCOP · Negocio 2: 1 te aplica (…)»). Si no hay nada para él, no pongas esa línea.
