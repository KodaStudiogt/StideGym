# Contrato de servicios Koda Studio – Gimnasio: puntos clave (BORRADOR)

> **Aviso:** hoja de términos preparada por Koda Studio, que no es un despacho de abogados. No es el contrato final. Un abogado colegiado en Guatemala debe redactar la versión que se firme (forma, capacidad y representación de las partes, timbres fiscales o impuestos de documento, etc.). «verificar con abogado» todo lo que depende de la ley guatemalteca: Código Civil, Código de Comercio, Ley de Derecho de Autor y Derechos Conexos (Decreto 33-98), Decreto 47-2008 sobre firma electrónica y normativa tributaria.

---

## 1. Partes
- **Proveedor:** Koda Studio, [POR DEFINIR por Koda: razón social, NIT, representante legal y su acreditación].
- **Cliente:** nombre comercial **StideGym**; [POR DEFINIR: razón social o nombre del propietario, NIT, domicilio, representante legal y documento que acredita la representación].

## 2. Objeto y alcance

**Incluido:**
1. Diseño y desarrollo de la tienda en línea: catálogo por categorías (proteínas, creatina, pre-entrenos, termogénicos, vitaminas, accesorios), ficha de producto, carrito y checkout.
2. Integración del **pago con tarjeta** con [POR DEFINIR: pasarela] (modalidad hospedada o con campos alojados, de forma que la tienda no reciba los datos de la tarjeta).
3. **Botón de WhatsApp Business** (enlace al chat).
4. **Mensajes automáticos por la WhatsApp Cloud API de Meta**: [POR DEFINIR: número de plantillas, p. ej. 3: confirmación de pedido, envío, entrega], gestión del opt-in y del opt-out.
5. Base de datos de pedidos y clientes en **Supabase** y alojamiento en **Vercel**.
6. Panel o vista básica para que el Gimnasio consulte pedidos [POR DEFINIR: ¿panel propio o el dashboard de Supabase?].
7. Carga inicial de **[POR DEFINIR: 16] productos** a partir de la información que entregue el Gimnasio.
8. Borradores legales (términos de venta, aviso de privacidad, guía de suplementos) **para que los revise el abogado del Gimnasio**. Koda no presta asesoría legal ni regulatoria.

**Excluido, salvo que se cotice aparte:** migración de datos de clientes y pedidos desde Wix; fotografía de producto; redacción publicitaria; gestión de redes sociales o pauta; integración FEL automática [POR DEFINIR: ¿incluida?]; control de inventario con un ERP o POS; app móvil; trámites ante el MSPAS, la SAT o Meta en nombre del Gimnasio; costos de los servicios de terceros.

**Condición sobre los productos:** Koda solo publicará los productos para los que el Gimnasio entregue la documentación de registro sanitario (ver `suplementos.md`, sección 3.2). Koda puede negarse a publicar un producto que parezca no cumplir la normativa (en concreto, «Precursor», hasta que se aclare qué es).

## 3. Entregables y calendario

| Hito | Entregable | Fecha |
| --- | --- | --- |
| H1 | Diseño aprobado (maquetas) | [POR DEFINIR] |
| H2 | Tienda en entorno de pruebas con pagos en sandbox | [POR DEFINIR] |
| H3 | Integración de WhatsApp con plantillas aprobadas por Meta | [POR DEFINIR] |
| H4 | Puesta en producción | [POR DEFINIR] |
| H5 | Entrega del código, accesos y documentación técnica | [POR DEFINIR] |

- **Aceptación:** el Gimnasio tiene [POR DEFINIR: 5] días hábiles para aprobar cada hito o comunicar observaciones concretas. Si no responde en ese plazo, el hito se da por aprobado. «verificar con abogado».
- **Dependencias:** los plazos se mueven si el Gimnasio se retrasa en entregar contenidos o accesos, o si Meta o la pasarela tardan en aprobar (verificación del negocio, plantillas, afiliación de comercio). Koda no responde por esos retrasos.

## 4. Precio y forma de pago
- Precio total: **[POR DEFINIR: Q ___]** [POR DEFINIR: ¿incluye IVA?]. «verificar con abogado» o con el contador el régimen tributario de Koda (general o pequeño contribuyente) y si aplican retenciones de IVA o ISR.
- Calendario de pagos propuesto: [POR DEFINIR: p. ej. 50 % al firmar, 30 % en H2, 20 % en H4].
- Factura FEL por cada pago. Plazo de pago de [POR DEFINIR: 10] días desde la factura. Si hay mora: [POR DEFINIR: interés], y Koda puede suspender los trabajos.
- **Servicios de terceros** (Supabase, Vercel, dominio, Meta por conversación o plantilla, comisiones de la pasarela, certificador FEL): **los paga directamente el Gimnasio**, con su tarjeta y a su nombre.

## 5. Cambios de alcance
- Cualquier cambio se pide por escrito. Koda lo cotiza (costo y efecto en el plazo) y solo lo ejecuta cuando el Gimnasio lo aprueba por escrito (el correo sirve, «verificar con abogado»).
- Incluye [POR DEFINIR: 2] rondas de revisión de diseño. Las rondas extra se cobran a [POR DEFINIR: Q ___ por hora].

## 6. Propiedad intelectual

| Elemento | Titular | Detalle |
| --- | --- | --- |
| **Código específico de la tienda** | **Gimnasio**, cuando haya pagado el total | Cesión de los derechos patrimoniales al pagar el 100 %. Hasta entonces, licencia de uso. «verificar con abogado»: la Ley de Derecho de Autor regula los programas de ordenador y las obras por encargo. Hay que confirmar la forma y el alcance de la cesión (si debe hacerse por escrito, qué derechos, territorio y plazo). |
| **Componentes, librerías y plantillas propias de Koda que existían antes** o que sean de uso general | **Koda** | Licencia **no exclusiva, perpetua, gratuita e irrevocable** para que el Gimnasio los use dentro de su tienda. Koda puede reutilizarlos en otros proyectos (sin datos ni contenidos del Gimnasio). |
| **Software de código abierto** | Sus autores | Se rige por su licencia (MIT, Apache 2.0, etc.). Koda entregará la lista de dependencias y sus licencias y no usará licencias que obliguen a publicar el código del Gimnasio sin avisarle antes. |
| **Contenidos del Gimnasio** (logo, marca, textos, precios, fotos propias, datos de clientes) | **Gimnasio** | El Gimnasio garantiza que tiene los derechos. Koda los usa solo para el proyecto. |
| **Fotos y marcas de fabricantes** (Beyond, etc.) | Sus titulares | El Gimnasio se encarga de tener la autorización del fabricante o distribuidor. [POR DEFINIR] |
| **Diseño visual** | **Gimnasio**, al pagar el total | Koda puede mostrar el proyecto en su portafolio salvo que el Gimnasio se oponga por escrito [POR DEFINIR]. |

## 7. Cuentas a nombre del Gimnasio

Todas las cuentas de servicios **las abre el Gimnasio, a su nombre y con su correo corporativo**. Koda entra como **colaborador o administrador invitado**, nunca como propietario:

| Cuenta | Titular | Acceso de Koda |
| --- | --- | --- |
| Meta Business Manager (Business Portfolio), con verificación del negocio | Gimnasio | Administrador o socio, revocable |
| Cuenta de WhatsApp Business (WABA) y **número de teléfono** | Gimnasio | Mediante el Business Manager |
| Comercio afiliado en la pasarela de pago | Gimnasio (es quien recibe el dinero) | Claves de desarrollo o rol técnico |
| Organización de Supabase | Gimnasio | Miembro *developer* o *admin* |
| Equipo de Vercel | Gimnasio | Miembro |
| Dominio y DNS | Gimnasio | Delegado |
| Repositorio de código | [POR DEFINIR: organización de GitHub del Gimnasio, o la de KodaStudioGT con transferencia al final] | — |
| Certificador FEL / SAT | Gimnasio | Ninguno, o solo credenciales de API |

- Koda no guarda contraseñas en canales inseguros. Se usa un gestor de contraseñas compartido o invitaciones por rol.
- Al terminar el contrato, Koda entrega o confirma todos los accesos y el Gimnasio puede **revocar** los suyos.
- La responsabilidad por el cumplimiento de las políticas de Meta y de la pasarela, y por la veracidad de la información de la tienda, es del Gimnasio como titular.

## 8. Datos personales
- El Gimnasio es el **responsable** de los datos de sus clientes. Koda actúa como **encargado** cuando accede a ellos para dar soporte.
- Koda se compromete a: tratarlos solo siguiendo las instrucciones del Gimnasio; no usarlos para otros fines; dar acceso solo al personal que lo necesite; aplicar medidas de seguridad (RLS en Supabase, claves de servicio solo en el servidor, autenticación de dos factores en las cuentas); avisar al Gimnasio de cualquier incidente en un plazo de [POR DEFINIR: 48/72] horas; borrar o devolver los datos cuando termine el contrato.
- «verificar con abogado» la ley aplicable a falta de una ley general de datos personales.

## 9. Garantía y soporte
- **Garantía de errores:** [POR DEFINIR: 60/90] días desde la puesta en producción. Koda corrige gratis los errores que sean responsabilidad suya, es decir, comportamientos que no se ajustan a lo acordado. No cubre cambios hechos por terceros, cambios de API de Meta, la pasarela, Supabase o Vercel, ni contenidos cargados por el Gimnasio.
- **Soporte posterior (opcional):** plan mensual de [POR DEFINIR: Q ___ / mes] con [POR DEFINIR: X] horas, tiempos de respuesta [POR DEFINIR: crítico X h, normal X días hábiles], actualizaciones de dependencias y monitoreo. Horario: [POR DEFINIR].
- **Capacitación:** [POR DEFINIR: 1 sesión de X h] para gestionar productos y pedidos.

## 10. Confidencialidad
Las dos partes guardan reserva sobre la información confidencial de la otra (datos de clientes, precios de compra, credenciales, código) durante el contrato y [POR DEFINIR: 2/3] años después. Los datos personales y las credenciales se protegen sin límite de tiempo.

## 11. Responsabilidad
- La responsabilidad total de Koda se limita a [POR DEFINIR: el total pagado en los últimos 12 meses / el precio del contrato], salvo en caso de dolo o culpa grave. «verificar con abogado» si esa limitación es válida.
- Koda **no responde** por: la legalidad de los productos (registro sanitario, ingredientes), las afirmaciones publicitarias que apruebe el Gimnasio, los textos legales publicados sin revisión del abogado, las decisiones de Meta o de la pasarela (bloqueos, rechazos, contracargos), las caídas de servicios de terceros ni las obligaciones fiscales del Gimnasio.
- El Gimnasio **mantiene indemne** a Koda frente a reclamos que vengan de los productos que vende, de los contenidos que entrega o del incumplimiento de las normas sanitarias o de consumo. «verificar con abogado».

## 12. Terminación
- Por mutuo acuerdo; por incumplimiento no corregido en [POR DEFINIR: 15] días desde el aviso escrito; o por conveniencia de cualquiera de las partes con [POR DEFINIR: 30] días de preaviso.
- Si el contrato termina: el Gimnasio paga el trabajo hecho hasta la fecha. Koda entrega el código y los accesos correspondientes a lo pagado. Se aplican las cláusulas de datos personales (devolución o borrado) y de confidencialidad.

## 13. Ley y controversias
Leyes de Guatemala. [POR DEFINIR: tribunales de la ciudad de Guatemala, o arbitraje (p. ej. CENAC o CRECIG)] tras un intento de negociación directa de [POR DEFINIR: 15] días. «verificar con abogado».

## 14. Anexos sugeridos
A. Alcance detallado y maquetas. B. Calendario. C. Acuerdo de tratamiento de datos. D. Lista de dependencias y licencias. E. Inventario de cuentas y accesos.
