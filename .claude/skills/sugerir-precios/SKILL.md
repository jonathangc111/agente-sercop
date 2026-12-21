---
name: sugerir-precios
description: Sugiere al usuario un precio a cotizar para los productos de una ínfima, a partir de los precios que él mismo puso antes en productos iguales o equivalentes del mismo negocio. Usar en la revisión automática después de los veredictos, o cuando el usuario pida «sugiéreme precios», «qué precio le pongo» o similar.
---

# Sugerir precios a cotizar

En la bandeja Aplicar, cada producto tiene su **Precio Unitario Ofertado** (sin IVA). Si el negocio tiene encendido «Ingresar Precio Proveedor» (`negocios/<id>.precioProveedor`, encendido si falta), el usuario escribe el costo de su proveedor y el panel calcula el ofertado con su margen. Con él puedes sugerirle precio cuando llega un producto parecido. Es una **sugerencia**: el panel la muestra en otro color y solo cuenta cuando el usuario la acepta.

**Nunca** escribas en `precios` ni en `cotizacion`, ni uses precios de otro negocio, de internet o de tu memoria. Sin un precio suyo que lo respalde, no hay sugerencia.

## 1. ¿Hace falta?

1. `db_list bandeja` (`limit` 1000). Por cada negocio, arma su **historial** con las entradas `porNegocio.<negocio>.precios` de todos los procesos, también los vencidos:
   - El precio por unidad es `unitario`. Las entradas antiguas (versión 2.4) no lo tienen: ahí `precio` es el total de la fila, y el unitario es `precio` ÷ cantidad. La cantidad es la de la propia entrada (`cantidad`); si no la tiene, la del artículo con esa descripción y unidad en `anexosLeidos.items` (o en `detalle.items` si no hay especificaciones).
   - Si la entrada trae `proveedor`, ese es el costo por unidad que le cobró su proveedor: guárdalo también en el historial.
   - Una entrada sin `unitario` ni `precio` (solo tiene `margen`) no es un precio: sáltala.
   - Una entrada con `clave: "general"` solo sirve si la ínfima tiene **un único** artículo. Si agrupa varios, sáltala: no se sabe cuánto vale cada uno.
   - En una entrada antigua, sin cantidad mayor que cero, sáltala.
2. Si un negocio no tiene historial, no hagas nada para él.
3. Procesos que necesitan sugerencia en ese negocio: vigentes, con `anexosLeidos.items`, `estado` `aplicar` o `interesa`, o `nueva`/`vista` con veredicto `aplica` o `duda`; con algún artículo sin precio del usuario; y sin `sugeridosEn`, o con algún precio del historial (`en`) posterior a `sugeridosEn`.

## 2. Encontrar el producto equivalente

Compara por **significado**, no por texto: «alcohol antiséptico 70 %» y «alcohol etílico 70°» son lo mismo. Para sugerir, deben coincidir:

- el producto y su uso;
- la concentración (70 % no es 96 %; clorhexidina 2 % no es 4 %);
- lo que cambie el precio: talla, material, con o sin dosificador, estéril o no;
- la unidad. Si la presentación es otra pero la equivalencia es exacta y conocida (1 litro = 1000 ml; 1 galón = 3,785 litros; caja de 100 = 100 unidades, si ambos textos lo dicen), convierte el precio por unidad y dilo en el `motivo`. Si hay que suponer algo, no sugieras.

Ante la duda, **no sugieras**: un precio equivocado cuesta más que un campo vacío.

Si hay varios precios del mismo producto, usa el **más reciente**. Si el usuario corrigió una sugerencia (la entrada tiene `sugerido` distinto de su precio), manda su corrección.

## 3. Guardar

Un `update` por proceso, con su `ifVersion`, del campo `porNegocio` **completo** (copia todo tal como está) y solo agrega en la entrada del negocio:

```
"sugeridosEn": "<ahora ISO>",
"sugeridos": [{"descripcion": "<copiada tal cual del artículo>", "unidad": "<copiada tal cual>", "unitario": 2.5,
  "motivo": "Es el mismo alcohol al 70 % que cotizaste a $ 2,50 por litro el 3 de diciembre.",
  "basadoEn": "NIC-…", "cantidadBase": 120, "en": "<ahora ISO>"}]
```

- Guarda una entrada por **cada artículo** de `anexosLeidos.items`, en el mismo orden; en los que no tengan sugerencia, `unitario: null` y sin los demás campos. Así el panel sabe a cuál corresponde aunque haya artículos repetidos.
- `unitario` es por la unidad del artículo **nuevo**. No calcules el total: lo hace el panel con las unidades que piden.
- Si el negocio usa el precio del proveedor y la entrada en que te basas trae `proveedor`, agrega `"proveedor": <costo por la unidad del artículo nuevo>` y habla de ese costo en el `motivo` («Tu proveedor te cobró $ 2,00 por litro el 3 de diciembre»). El panel calcula el ofertado con el margen actual. Si no trae `proveedor`, no lo inventes ni lo deduzcas del ofertado.
- `motivo`: una frase corta, para el usuario, con el precio por unidad, la fecha y, si convertiste la presentación, cómo.
- Si no encontraste ninguna, guarda `sugeridos: []` con `sugeridosEn`, para no repetir el trabajo.

## 4. Reportar

En el chat, di qué productos tienen precio sugerido y de dónde sale cada uno, y recuerda que debe aceptarlos en la bandeja Aplicar. En la revisión automática, agrega al resumen «· N precios sugeridos» si hay alguno.
