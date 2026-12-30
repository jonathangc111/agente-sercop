# Novedades del agente SERCOP

## 2.10.0
- **Pestaña nueva «Consultas Históricas».** Con «Cargar archivo de ínfimas» eliges un Excel o CSV: el panel encuentra la columna del código y arma la lista. El agente busca cada una en el portal y muestra sus fechas, si sigue activa o ya cerró y, si cerró, los proveedores, quién ganó y el precio de cierre de cada producto.
- **Marca las que aplicaste** («Estoy aplicando» o «Apliqué»): las que tienes en «Aplicar», las que cotizaste y aquellas en que tu RUC consta como participante. Sin análisis ni veredictos.
- Las consultas avanzan solas por tandas en cada revisión automática. Para no esperar, escribe «consulta mis históricas» en Claude.
- **El agente gasta menos de tu plan:** las órdenes de compra bien formadas las lee ahora un programa, que comprueba que las cuentas cuadren. Claude solo lee las demás.
- **El panel avisa si la revisión automática dejó de correr** (Claude cerrado o la tarea en pausa), en lugar de seguir anunciando la próxima.

## 2.9.0
- **Precio de cierre por producto.** Cuando la entidad publica la orden de compra, el agente la lee y la bandeja «Aplicar» muestra a qué precio unitario, sin IVA, se compró cada producto, gane quien gane.
- **Columna «Resultado» en «Aplicar»,** a la vista y sin clics: si la ínfima ya está finalizada, qué proveedores participaron, quién ganó y por cuánto. Si ganaste tú, lo dice. Si se cerró sin compra, muestra el motivo.
- Si no hay orden de compra, el agente busca la factura que registra la entidad y muestra al ganador como «probable» cuando la factura no nombra la ínfima. En la bandeja principal aparece el botón «🏆 Ver quién ganó».
- **Gasta muy poco de tu plan:** lo consulta un programa, una vez al día, solo para las ínfimas cerradas que marcaste «Aplicar» o «Me interesa». Cada orden de compra se lee una sola vez.
- El **código de la ínfima** es ahora la primera columna de «Aplicar».
- Son precios de otros proveedores: solo informan. No cambian tus precios ni salen en tus cotizaciones o en el Excel.

## 2.8.0
- **«Exportar a Excel» ya no descarga: abre la hoja al instante**, dentro del panel. Seleccionas celdas, filas o columnas como en Excel, copias y pegas en Excel, Word o un correo, con formato y con los números listos para sumar.
- Con «Ocultar costo y margen», el costo del proveedor y tu margen no salen ni en lo que copias ni en el archivo.
- El archivo sigue disponible en «Descargar archivo», dentro de la misma vista.

## 2.7.0
- **Precio del proveedor y margen, por negocio.** En «Reglas del negocio» hay dos ajustes nuevos: «Ingresar Precio Proveedor» (encendido) y «Margen de retribución %» (15).
- En la bandeja «Aplicar» hay dos columnas nuevas, **«Precio Un Prov»** y **«Costo Total Prov»**. Escribes lo que te cobra tu proveedor y el panel calcula el precio que ofertas: proveedor ÷ (1 − margen). Si apagas el ajuste, las dos columnas se ocultan y escribes tú el precio, como antes.
- La columna **«Margen de retribución»** empieza con el margen general y se puede cambiar en cada ítem, o en toda la ínfima con un botón. El precio se recalcula al momento.
- Dos columnas cambian de nombre: **«Precio Unitario Ofertado»** y **«Total Ofertado Sin Iva»**.
- Si cambias el margen, se recalculan las ínfimas que aún no tienen cotización, menos los ítems con margen propio. El costo y el margen nunca salen en la cotización, y las plantillas siguen igual.
- **La cotización lleva el código CPC de cada producto**, tomado de las especificaciones o del ítem del portal, aunque estén escritos distinto. Si alguno no queda claro, el panel te avisa antes de enviar. También sale en el formato del agente.
- **El plazo de entrega dice qué tipo de días son** (calendario, laborables, hábiles o término), según lo que pida la entidad en las especificaciones o en el portal. Puedes cambiarlo antes de enviar.
- La bandeja «Aplicar» es más corta: ya no tiene las columnas «Objeto» y «Veredicto». El veredicto se abre con el botón **«Ver veredicto»** y el objeto está en «Ver detalle». El Excel conserva las dos columnas.

## 2.6.1
- La cotización lleva un solo número: si tu plantilla ya trae uno escrito (por ejemplo «N° COT-2026-026»), se reemplaza por el que toca y se conservan sus letras («COT-2026-0001»).

## 2.6.0
- **Cada negocio numera sus cotizaciones por separado** (2026-0001, 2026-0002…) y vuelve a empezar cada año. El número sale en el PDF, el Word, el nombre del archivo y el correo.
- La ínfima toma su número la primera vez que envías o descargas su cotización y lo conserva si la envías de nuevo.
- En «Reglas del negocio» → «Numeración de cotizaciones» puedes poner el próximo número, para seguir la secuencia que ya llevabas.

## 2.5.1
- La cotización con tu plantilla reconoce más nombres de campo: ahora también llena el nombre, el RUC, el correo y el teléfono de la entidad, aunque tu plantilla los llame distinto («Nombre Entidad», «Correo Electrónico Entidad», «RUC Entidad / Ínfima»…).
- Los datos de la entidad nunca se escriben en la columna de tu empresa.

## 2.5.0
- En «Aplicar» ahora escribes el **precio unitario sin IVA** de cada producto, y la nueva columna **«Total sin IVA»** lo multiplica por las unidades. El Excel y la cotización en PDF muestran las dos columnas.
- Los precios que ya tenías se convierten solos: el total no cambia y el unitario sale de dividirlo para las unidades. Revísalos.
- Los precios sugeridos también son por unidad.
- **La cotización ya usa tu plantilla de Word** (la que subes en «Reglas del negocio»): se llena con la entidad, el código, los productos, los subtotales, el IVA y el total. Te llega en PDF y también en Word, por si quieres cambiar algo.
- Antes de enviar puedes revisar el plazo de entrega y la vigencia de la oferta. Si la plantilla no se puede usar, el panel te avisa y usa el formato del agente.

## 2.4.0
El archivo adjunto manda.
- Tu agente lee **siempre** las especificaciones técnicas antes de decirte que algo te aplica o tiene duda, sin el máximo de 5 por revisión. Ya no es un ajuste que se pueda apagar. Puede consumir más de tu plan.
- Productos, unidades y cantidades salen del **archivo adjunto**. Si el portal dice otra cosa, vale el archivo y el veredicto te muestra la diferencia.
- Ya no descarta por «poca cantidad» según el portal: primero lee el archivo. Solo descarta sin leer lo que es evidente por el tipo de compra.
- Si una especificación aún no se pudo leer, verás **«Por confirmar»** en vez de «Te aplica» o «Duda».
- Al abrir un veredicto o el enlace al portal, la ínfima queda como leída: se quita la negrita y baja el número **«Por revisar»**, que ahora cuenta solo las que aún no abres. Las leídas siguen en «Todas».
- **Precios sugeridos:** tu agente recuerda los precios que pones y, cuando llega un producto igual o equivalente, te sugiere uno según las unidades que piden. Sale en violeta, con el motivo, y solo cuenta cuando pulsas «Usar». Si lo corriges, aprende.
- **IVA por producto:** en «Aplicar» marcas qué productos cobran IVA, y el porcentaje lo pones en «Reglas del negocio». La cotización separa lo que lleva IVA de lo que no, y tu agente recuerda la marca para la próxima vez.
- Nuevo botón **«Enviar cotización»** en la bandeja «Aplicar»: crea el PDF con los datos de tu empresa, los productos y el total, te lo manda a tu «Email cotizador» (nunca a la entidad) y marca la ínfima como «Cotización enviada». Necesita **Gmail conectado** en Claude (Configuración → Conectores).
- Nueva columna **«Precio a cotizar»** en la bandeja «Aplicar»: escribe el precio total por las unidades de cada fila, en dólares, se guarda solo y sale en el Excel.
- Nuevo campo **«Plantilla para cotizaciones»** en las Reglas de cada negocio: elige tu documento de Word (.docx, hasta 3 MB), cámbialo, descárgalo o quítalo. Por ahora solo se guarda.
- En las listas, el icono de la hojita junto al veredicto ahora es un texto claro: **«✓ Especificaciones leídas»**.

## 2.3.0
- Nuevo botón **«Exportar a Excel»** en la bandeja «Aplicar»: descarga la misma tabla que ves en pantalla (con tu búsqueda y el ajuste «Agrupar ítems al aplicar»), con el código del proceso como primera columna.

## 2.2.0
Nueva bandeja «Aplicar» para dar seguimiento a las ínfimas que vas a cotizar.
- Nuevo estado **«Aplicar»**: en cualquier ínfima de tu bandeja (nueva o marcada «Me interesa») pulsa «Aplicar» y pasa a su propia bandeja, **Aplicar**, separada de las demás, para darle seguimiento. Esa bandeja se ve en lista, con fecha límite, veredicto, objeto, entidad, provincia y, por cada ínfima, sus artículos con unidad de medida y total de unidades (de las especificaciones técnicas si ya se leyeron; si no, del portal). Si te equivocas, pulsa «Aplicando ✓» y vuelve como «Me interesa».
- Nuevo ajuste por negocio **«Agrupar ítems al aplicar»** en Reglas del negocio. En la bandeja «Aplicar»: apagado, ves cada artículo en su fila; encendido, una sola fila por ínfima con su ítem general y el total de unidades.
- Las especificaciones técnicas de cada ínfima se leen **una sola vez**: el agente guarda en tu panel, con el código de la ínfima, cada artículo con su nombre, número de unidades y unidad de medida, y después usa lo guardado en vez de volver a leer los archivos.

## 2.1.0
Veredictos más claros sobre las especificaciones técnicas.
- Cada veredicto dice **con qué modelo se analizó** (Opus o Sonnet) y cuándo.
- Un indicador muestra si tu agente **revisó las especificaciones técnicas** adjuntas (cuántos archivos de cuántos), si aún no las revisó o si no hay archivos. Si un archivo no se pudo leer, dice cuál y por qué.
- Nueva sección **«Unidades tomadas de las especificaciones técnicas»**: los ítems de los archivos adjuntos que son tuyos, con unidad, cantidad, de qué archivo salió y el total. También puedes ver todos los ítems que piden los archivos.
- Ahora también lee imágenes y archivos de texto adjuntos, además de PDF, Word y Excel.
- Nueva sección **«Datos de la empresa»** en Reglas del negocio, para cada negocio: RUC, razón social, dirección, teléfono, email y email cotizador. Vienen con valores por defecto: cámbialos por los tuyos.

## 2.0.0
Varios negocios en un mismo panel.
- Si manejas varios negocios o empresas, cada uno tiene **sus propias palabras, reglas, bandeja, marcas y lecciones**, sin mezclarse. Los eliges arriba del panel, en la franja azul, con cuántos procesos te aplican en cada uno.
- Agrega, renombra o quita negocios en **Reglas del negocio → Tus negocios**.
- Una sola revisión automática para todos: cada proceso se trae y sus anexos se leen una sola vez, y se analiza por separado para cada negocio cuyas palabras coincidieron.
- Al actualizar, tus datos pasan a tu primer negocio sin perder nada. Si tienes un solo negocio, el panel se ve igual que antes.

## 1.1.2
- Nuevo interruptor en **Reglas del negocio**: «Ocultar los procesos que no te aplican». Con él, tu bandeja muestra solo los que te aplican y los que tienen duda (los que marcaste «Me interesa» siempre se ven). Tu agente guarda sus códigos y no los vuelve a analizar.
- En la vista de lista, cada tabla tiene su barra para moverse a la derecha siempre visible y los títulos de las columnas quedan fijos.

## 1.1.1
- El código de la ínfima cuantía aparece junto al veredicto, con un botón para copiarlo.
- En la vista de lista, la columna **Código** está antes de **Entidad** y se ve completa.
- Ya no aparecen recuadros vacíos arriba del panel cuando no hay avisos.
- Guía de instalación más clara.

## 1.1.0
Tu agente aprende de tus marcas.
- Al descartar un proceso, o al marcar «Me interesa» uno que tu agente creía que no te aplicaba, el panel te pregunta el motivo con un clic (opcional).
- Con tus marcas y motivos, tu agente te propone lecciones («El alcohol isopropílico también nos interesa…»). Las aceptas, editas o rechazas en **Reglas del negocio**; solo usa las que aceptas.
- En **Reglas del negocio** ves cuánto coincide tu agente con tu criterio.

## 1.0.0
Primera versión para compartir.
- Busca tus palabras en las Necesidades de Contratación (ínfimas cuantías) del SERCOP y las deja en tu panel privado «Mi panel SERCOP».
- Trae ítems, cantidades y forma de pago, y lee los anexos (especificaciones técnicas) cuando lo pides o marcas «Me interesa».
- Da un veredicto por proceso según las reglas de tu negocio: te aplica, tiene una duda o no te aplica.
- Revisión automática con el horario, la frecuencia (desde cada 15 minutos) y el modelo que elijas en la pestaña Revisión.
- Instalación con «instálame» y actualización con «actualízate».
