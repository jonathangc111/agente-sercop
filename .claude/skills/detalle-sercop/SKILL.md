---
name: detalle-sercop
description: Abre el detalle de un proceso del SERCOP (ítems, cantidades, forma de pago, anexos) y lo guarda en el panel del usuario; lee las especificaciones técnicas adjuntas (obligatorio antes de decir que un proceso aplica o tiene duda) y guarda sus artículos. Usar cuando haya procesos nuevos en la bandeja sin detalle, o cuando el usuario pida ver ítems, cantidades, especificaciones, documentos o anexos de un proceso.
---

# Detalle, ítems y anexos de un proceso

Dos niveles, del barato al caro:

1. **Detalle** (una página HTML pequeña): ítems, cantidades, forma de pago y lista de anexos. Se hace **automáticamente para cada proceso nuevo** de la bandeja.
2. **Lectura de las especificaciones** (PDF/Word/Excel/imágenes, pueden tener decenas de páginas): **obligatoria** para todo proceso que no sea un descarte claro (criba del skill `analizar-sercop`), antes de dar el veredicto; y cuando el usuario la pida. **Lo que dice el archivo manda sobre el detalle del portal.**

## 1. Detalle

### 1.1 Descargar

El enlace del detalle está en `bandeja/<codigo>.enlace`. Una petición por proceso, una tras otra, con ~1,5 s de pausa:

```
curl.exe -s -m 60 -A "Mozilla/5.0" "ENLACE" -o "datos/detalle-CODIGO.html"
```

(`curl` en Mac/Linux.) No hace falta cookie.

### 1.2 Extraer sin leer todo el HTML

No leas el archivo completo (gasta mucho). Usa la herramienta **Grep** sobre `datos/detalle-CODIGO.html`:

| Qué | Grep |
|---|---|
| Ítems | patrón `multiline-text`, modo `content`, `-B 0 -A 1`. Cada ítem sale en dos líneas: `<td>N</td><td>CPC</td><td>CATEGORÍA CPC</td><td class="multiline-text">DESCRIPCIÓN</td><td>UNIDAD</td>` y en la siguiente `<td>CANTIDAD</td>`. Si no hay coincidencias, prueba con el patrón `<td>\d+</td><td>\d{5,}</td>` y `-A 2` (formato antiguo de 5 columnas). |
| Forma de pago | patrón `Forma de Pago`, `-A 5`: el texto está en el primer `<td>`. |
| Anexos | patrón `<td> [^<]+ </td>\|ExeGENBajarArchivoGeneral\.cpe\?Archivo=[^"]+`, con `-o` (solo coincidencias). Salen en pares: la descripción del documento y luego su enlace. |

Notas:
- Hay caracteres mal codificados en algunos textos (ej. `2â` en vez de `2”`): límpialos con sentido común.
- El enlace completo de un anexo es `https://www.compraspublicas.gob.ec/ProcesoContratacion/compras/GE/` + `ExeGENBajarArchivoGeneral.cpe?Archivo=...&idPath=...`. Cada lectura del detalle genera enlaces distintos, pero los anteriores siguen funcionando (verificado: válidos al menos varias horas). Si alguno falla, vuelve a descargar el detalle.

### 1.3 Unidades de los productos del usuario

- Un ítem **coincide** si su descripción contiene alguna palabra activa del panel, de cualquiera de los negocios del proceso (sin tildes, sin distinguir mayúsculas). Si la palabra tiene espacios al final (`gel  `), debe aparecer como palabra completa (no "gelatina").
- `unidades` = suma de `cantidad` de los ítems que coinciden.
- `loteGlobal` = `true` si el proceso tiene **un solo ítem**: entonces la cantidad del portal no es confiable (el detalle real suele estar en los anexos). Dilo así al usuario.

### 1.4 Guardar en el panel

`update` en `bandeja/<codigo>` (con su `ifVersion`), solo el campo `detalle`:

```
detalle: {
  items: [{n, cpc, categoria, descripcion, unidad, cantidad}],   // cantidad como número
  coinciden: [n, ...],          // números de ítem que coinciden
  unidades: <número>,
  loteGlobal: true|false,
  formaPago: "...",
  anexos: [{nombre, enlace}],
  leidoEn: <ahora ISO>
}
```

El detalle es común a todos los negocios: se trae una sola vez por proceso. Nunca toques `porNegocio` (estado, veredicto, marcas). Lotes de hasta 50 operaciones, un `db_write` a la vez.

## 2. Leer las especificaciones técnicas (obligatorio antes de un «aplica» o una «duda»)

**Se leen una sola vez por proceso.** Lo leído queda guardado en el panel, en `bandeja/<codigo>.anexosLeidos`, identificado por el código de la ínfima. Antes de descargar nada, revisa ese campo: si ya existe y tiene el campo `items` (aunque esté vacío), **no vuelvas a leer los anexos**; usa lo guardado (ítems, unidades, resumen) para el detalle, el veredicto y lo que le cuentes al usuario. Solo se vuelven a leer si la lectura es antigua y no tiene el campo `items`, si el usuario lo pide expresamente («vuelve a leer los anexos de …») o si el portal agregó anexos nuevos que no están en `anexosLeidos.documentos`; en ese caso lee solo los nuevos y suma sus ítems a los guardados.

**Lee todos los adjuntos, completos.** Los artículos suelen estar en una tabla en medio o al final del documento: no te quedes con las primeras páginas. Si un archivo no se descarga (error del portal, archivo vacío o una página HTML en su lugar), vuelve a bajar el detalle para tener un enlace nuevo y reintenta una vez; si ninguno se pudo descargar, **no guardes `anexosLeidos`**, para que la próxima revisión lo intente otra vez.

1. Descarga cada anexo, uno por uno con pausa, a `datos/anexos/CODIGO/`:
   ```
   curl.exe -s -m 120 -A "Mozilla/5.0" -J -O --output-dir "datos/anexos/CODIGO" "ENLACE_COMPLETO"
   ```
   (`-J -O` usa el nombre real del archivo, ej. `8936689.pdf`.) Si la carpeta no existe, créala antes.
2. Lee según el tipo:
   - **PDF:** con la herramienta Read. Si es largo o Read no puede con él, saca su texto completo con `pdftotext -layout -enc UTF-8 ARCHIVO.pdf ARCHIVO.txt` (desde Git Bash; viene con Git para Windows) y lee el `.txt`; si no está, lee por partes con `pages`. Si aun así solo pudiste leer una parte y no llegaste a la tabla de artículos, márcalo `leido: false` con la nota «solo se pudo leer una parte»: no lo des por revisado.
   - **DOCX / XLSX / PPTX:** son ZIP. Extrae con `tar -xf ARCHIVO -C CARPETA` (viene en Windows 10+ y Mac) y lee `word/document.xml`, `xl/sharedStrings.xml` o `ppt/slides/*.xml` ignorando las etiquetas.
   - **ZIP:** extráelo y lee lo que trae con estas mismas reglas.
   - **PDF escaneado:** Read muestra las páginas como imagen; lee ahí las tablas.
   - **Imágenes (JPG, PNG):** con la herramienta Read, que las muestra; lee lo que diga la imagen (tablas, cantidades).
   - **Texto (TXT, CSV):** con la herramienta Read.
   - **.doc / .xls antiguos, o un archivo que no abre:** si no puedes leerlos, márcalos como no leídos (`leido: false`) con el motivo; no inventes su contenido.
3. Guarda en el panel solo un resumen corto (nunca el documento): `update` en `bandeja/<codigo>` del campo
   ```
   anexosLeidos: {
     resumen: "2–4 frases: qué piden exactamente, presentación, concentraciones, plazos",
     puntos: ["requisito o dato clave", ...],    // máximo 8, frases cortas
     documentos: [{nombre, tipo: "PDF" | "Word" | "Excel" | "Imagen" | "Texto" | "Otro", leido: true | false, nota: "solo si no se leyó: por qué"}],
     items: [{descripcion, unidad, cantidad, cpc, documento}],   // cada artículo tal como lo piden los anexos
     plazo: {dias: 5, tipo: "calendario" | "laborables" | "hábiles" | "término" | null, texto: "frase del documento"},   // o null
     vigencia: 60,   // días de vigencia de la oferta que exigen, o null
     leidoEn: <ahora ISO>
   }
   ```
   - `plazo` y `vigencia` van en la cotización del usuario. `plazo` es el de **entrega o ejecución** (no el de pago ni el de garantía): `tipo` con la palabra que usa el documento («laborales» = `laborables`), y `null` si no la dice: **no la supongas**. Búscalo en las especificaciones y, si no está, en la forma de pago del portal. Si hay varios plazos distintos o no hay ninguno, `plazo: null` y explícalo en `puntos`. En `puntos` y `resumen` escribe siempre el tipo de días si el documento lo dice («5 días laborables»), nunca solo «5 días».
   - `documentos`: **todos** los anexos del proceso, leídos o no, para que el usuario vea qué se revisó.
   - `items`: **cada artículo o ítem** que piden las especificaciones: `descripcion` = el nombre específico del artículo como lo dice el documento (con presentación y concentración si las trae), `cantidad` = número de unidades (número, o `null` si no lo dice), `unidad` = unidad de medida (`null` si no la dice), `cpc` = su código CPC, solo dígitos (va en la cotización del usuario): el que diga el archivo para ese artículo; si no lo dice, el del ítem del portal que le corresponde (`detalle.items`), comparando descripción y cantidad; `null` si no está claro cuál es, nunca lo inventes. `documento` = de qué archivo salió. Guarda todos los ítems (hasta 150); si hay más, los 150 más relevantes para los negocios del usuario y dilo en `puntos`. Copia cantidades y unidades del archivo, **nunca las completes con las del portal** (el CPC es lo único que se toma del portal). Si los anexos no nombran artículos, guarda la lista vacía (`[]`), no omitas el campo.

   Destaca especialmente lo que toque los productos del usuario (presentación, concentración, cantidad real en lotes globales, registro sanitario, plazo de entrega, garantías, requisitos raros como "centro de servicio autorizado").
4. Borra los archivos descargados de `datos/anexos/CODIGO/` al terminar.

## 3. Contarle al usuario

Breve y en lenguaje de negocio: qué piden de sus productos (descripción, cantidad, unidad), cuántas unidades suman, si es lote global, si el archivo dice algo distinto del portal (vale el archivo), forma de pago y qué dicen los anexos si se leyeron. Termina con el enlace al panel.
