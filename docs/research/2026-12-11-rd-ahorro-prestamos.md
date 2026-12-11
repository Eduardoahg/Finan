# Ahorro y préstamos en República Dominicana: resumen para Finan

Investigado el 2026-12-11 (investigación web con fuentes, pedida por el usuario). Fuentes oficiales primero (DGII, Superintendencia de Bancos, Banco Central), luego tarifarios de entidades y prensa económica. **Las cifras de tasas cambian: son rangos de referencia, no valores para fijar en la app.**

Uso en el proyecto: base del diseño de la Fase 3 parte 3 (ahorro y metas) y de las partes 4–6 (`docs/ROADMAP.md`).

## 1. Cuentas de ahorro en bancos y asociaciones de ahorros y préstamos

- Regulación: bancos múltiples y asociaciones (APAP, Cibao, La Nacional, etc.) bajo la Ley Monetaria y Financiera 183-02 y supervisión de la Superintendencia de Bancos (SB). Mismas reglas para ambos.
- Cálculo del interés: sobre balance diario o balance promedio mensual, según la cuenta. Fórmula típica: `interés = balance × tasa nominal anual × días / 360` (base 360). Se paga y acredita mensualmente (capitaliza cada mes). [APAP, tarifario ago 2026; JMMB]
- Tasas típicas: muy bajas. Cuentas regulares 0.10 %–0.25 % nominal anual. Algunas con tasa escalonada por saldo (APAP Ahorro Flex: 0.25 % hasta RD$5,000; 1.25 % hasta RD$1 millón; 1.75 % por encima; cuenta Inversión hasta 6 % solo sobre RD$5 millones). Ahorro programado para vivienda ≈ 1.25 %. [APAP]
- Nominal vs TAE: la ley obliga a publicar la Tasa Anual Efectiva (combina tasa y cargos). En ahorros la TAE suele salir más baja (APAP: 0.25 % nominal = 0.23 % TAE). [Reglamento de Protección al Usuario, Art. 5 y 9]
- Cargos: balance mínimo, inactividad, estado de cuenta, etc., en tarifario; cambios de condiciones con 30 días de aviso. [Reglamento de Protección al Usuario, Art. 18, 19 y 24]
- Garantía de depósitos: Fondo de Contingencia hasta RD$1,860,000 por depositante en entidades reguladas (desde dic 2020; antes RD$500,000). **Las cooperativas NO están cubiertas.** [Acento, oct 2026]
- Tasa pasiva promedio (bancos múltiples, mayormente certificados): 7.4 % anual en jul 2026, tras 5.9 % en ene 2026. [Diario Libre con datos del BCRD]

## 2. Certificados financieros y depósitos a plazo

- Monto y plazo fijos, tasa fija durante el plazo. Se renuevan al vencer si no se cancelan.
- Tasas (APAP, ago 2026): normal hasta 6.40 %; sin redención anticipada hasta 9.25 %; digital hasta 8.35 % (apertura desde RD$5,000).
- Cancelación anticipada: se pierde parte del interés ganado: desde 10 % en certificados normales; en el digital 10 %–40 % según el tiempo, mínimo RD$175.
- Pago del interés: según contrato, mensual a una cuenta o reinvertido al capital. Sin regla general: la app debe dejar escoger.

## 3. Cooperativas de ahorro y crédito

- Regulación: Ley 127-64 e IDECOOP, no la SB. Sin Fondo de Contingencia. Proyecto de nueva ley desde oct 2025, aún no ley en oct 2026. [Acento, oct 2026; El Dinero]
- Tamaño: 2,332 cooperativas, más de RD$387,000 millones en activos (2024), segundo lugar del sistema tras los bancos. [El Dinero, ago 2024]

### Tipos de ahorro en una cooperativa

1. **Aportaciones (capital social):** cuota mensual obligatoria (en cooperativas de nómina suele ser % del salario; Coopsema: 1 % a aportaciones + 3 % a ahorro retirable). No se retiran mientras se es socio; se devuelven al salir (Coopsema: en 60 días, descontando deudas). No ganan interés sino **excedentes** una vez al año, decididos por la Asamblea. Coopnama los deposita automáticamente en la cuenta de aportaciones a finales de diciembre. [Coopsema, reglamento 2025; El Dinero]
2. **Ahorro retirable (a la vista):** se deposita cuando se quiera y se retira con límites (Coopsema: máximo dos retiros al mes; retirar más del 50 % reduce lo que te prestan). Sirve de garantía para préstamos. Suelen pagar más que los bancos: "hasta un 4 %" anual frente a < 1 % en bancos (declaración de 2022, no verificada para 2026). [Acento, ago 2022]
3. **Ahorro programado o especial:** para una meta (viaje, vehículo, vivienda). Solo se retira al cumplir el plazo; no sirve como garantía. [Coopsema]
4. **Ahorro infantil:** a nombre de un menor con tutor; Coopsema pide RD$500 de apertura.
5. **Ahorro navideño:** ej. Navicoop de Coopnama: descuento por nómina desde RD$200, 12 % anual (1 % mensual) **sin capitalizar** (interés simple), se entrega en diciembre y se renueva solo. [El Dinero]
6. **Certificados en cooperativas:** existen; no se encontraron tasas publicadas confiables.

### El caso del usuario

Cuenta de cooperativa a la que se le entra dinero cuando se quiera, sin fecha límite, con tasa fija que solo cambia si la cooperativa la cambia, y que "se va multiplicando": ahorro retirable o de aportación voluntaria con **interés compuesto**. No se pudo confirmar cada cuánto capitaliza cada cooperativa (mensual es lo común; Navicoop no capitaliza): la app debe dejar indicar si capitaliza y cada cuánto.

### Préstamos de cooperativa

- Monto ligado a lo ahorrado: ej. Coopsema: ordinario = un sueldo neto + 1 o 2 veces el ahorro retirable; "gerencial" hasta el monto ahorrado, que queda en garantía. [Coopsema]
- Requisitos: 3 meses de aportaciones; descuentos por aportaciones, ahorros y préstamos ≤ 60 % del sueldo bruto (40 % de ingresos netos si no es por nómina). Garante: otro socio con ahorros y sin deudas.
- Tasa: fijada por la cooperativa y revisable con aviso (Coopsema: 10 días); a menudo mensual (ej. préstamo "expreso" a 30 días con 1.5 %).
- Mora: Coopsema 2 % mensual sobre la cuota de capital atrasada tras 5 días de gracia.
- Pago anticipado: Coopsema permite saldar con ahorros o efectivo y exonera el 50 % de los intereses aún no generados.
- Reenganche (refinanciar): tras pagar el 50 % de las cuotas.
- Órdenes de compra: crédito en comercios afiliados, 6 meses sin intereses.
- Cada cooperativa tiene su reglamento: estas cifras son de un ejemplo real, no norma nacional.

## 4. Impuestos que tocan ahorros y movimientos

- **Retención de ISR sobre intereses:** 10 % del interés pagado a personas físicas, retenido por la entidad (Art. 306 bis del Código Tributario). La DGII dice que aplica "indistintamente de que sea una entidad regulada o no". Puede ser pago definitivo o a cuenta: quien declara IR-1 suma el interés bruto a sus ingresos y la carga real puede subir a 15–27 %. [DGII, consulta ene 2025; El Dinero, jul 2026]
  - No confirmado si todas las cooperativas retienen el 10 % a sus socios: opción por cuenta.
- **Impuesto a cheques y transferencias:** de 0.15 % a 0.20 % desde el 2026-07-03 (Ley 30-26). Lo paga quien envía; lo retiene el banco. [El Dinero y Diario Libre, jul 2026]
  - Aplica a: cheques, transferencias a terceros (mismo banco u otro), pagos de préstamos y tarjetas por transferencia, retiros con código hechos por terceros.
  - No aplica a: transferencias entre cuentas del mismo titular, retiros de efectivo del titular, pagos de impuestos, seguridad social y pensiones, transferencias internacionales.

## 5. Ahorro informal

- Datos: 33.8 % de los dominicanos guarda dinero en su casa o la de familiares; 6.8 % usa sanes; 16.9 % invierte en bienes. [ENIEF 2024 del BCRD, vía Revista Mercado]
- **San:** grupo con cuota fija semanal, quincenal o mensual; en cada período un participante (su "número" o turno) recibe todo lo reunido, hasta que todos cobran una vez. Sin interés: quien cobra temprano recibe un préstamo sin costo; quien cobra tarde hizo un ahorro forzoso. Riesgo: que alguien cobre y deje de pagar; casi siempre verbal. [El Día, jun 2026]
  - Ej.: 10 números × RD$5,000 mensuales = RD$50,000 por turno, 10 meses.
  - Puede haber organizador; sin fuente para una comisión típica.
- Alcancía o ahorro en casa: sin interés ni protección.

## 6. Préstamos

### Bancos y asociaciones

- Método: cuota fija (francés), interés sobre saldo insoluto, base 360: `interés del período = saldo × tasa anual × días / 360`. Al principio casi toda la cuota es interés. [APAP; El Dinero]
- Tasas promedio (BCRD, jul 2026): consumo 18.6 %, hipotecario 11.71 %, comercial 12.65 %; activa promedio 13.79 %. Consumo sin tarjeta: 19.41 % (sep 2026).
- Tasas "desde" APAP (ago 2026): hipotecario 12.50 %; personal sin garantía 15.35 % (TAE 20.25 %); vehículo nuevo 18.80 %, usado 20.45 %; con garantía de ahorro o certificado 12.16 %.
- Tasa fija por un tiempo: hipotecas y vehículos suelen tener tasa fija 3, 5 o 7 años y luego variable, revisable con 30 días de aviso; algunos contratos la revisan si te atrasas 2 cuotas seguidas. La cuota cambia cuando cambia la tasa. [Acento, oct 2025; APAP, contrato de prenda]
- Seguros dentro de la cuota: vida (desgravamen) en casi todos; hipotecas también incendio; vehículos seguro del vehículo. Mensual en la cuota o pago único sumado al préstamo. El banco debe ofrecer al menos 3 aseguradoras. [Reglamento de Protección al Usuario, Art. 22]
- Gastos de cierre: APAP consumo 3.5 % del monto (mín. RD$3,000, máx. RD$6,000). En hipotecas además tasación, gastos legales y notariales e impuestos (pueden sumar cientos de miles). Se recibe menos de lo prestado, así que el costo real sube (ej. de Acento: 14 % nominal termina en 16.7 %).
- Mora: APAP 5 % mensual sobre la cuota atrasada. La ley exige que el contrato diga cómo se calcula, sin tope.
- Pago anticipado: permitido, con posible penalidad contractual. APAP: 3 % del capital pendiente al cancelar préstamos sin garantía de 0 a 36 meses; posible cargo por abonos > 20 % del capital. Sin penalidad si se cancela por un cambio de condiciones antes de que entre en vigor.
- Regla 2026: la SB prohíbe condicionar el pago de un préstamo a otras deudas (incumplimiento cruzado). [SB, circular 2026]

### Tarjetas de crédito

- Tasa ≈ 5 % mensual (60 % anual nominal) en APAP; promedio del mercado 58.35 % anual (sep 2026). [APAP; Revista Mercado, nov 2026]
- Cobro: solo si no se paga el total antes de la fecha límite. Interés sobre el saldo promedio diario de capital; prohibido cobrar interés sobre interés. [Reglamento de Tarjetas de Crédito, Art. 19]
- Fechas: corte y fecha límite de pago; el reglamento no fija los días entre ambas.
- Pago mínimo: lo define cada banco en el contrato.
- Cargos: mora (si no se cubre el mínimo), sobregiro, avance de efectivo; comisiones libres pero publicadas.
- Extrafinanciamientos / compras en cuotas: cuotas fijas sobre saldo, aparte del balance de la tarjeta (Art. 13).

### Préstamos informales y fintech

- Prestamista: "20 mensual y 10 quincenal": se paga el rédito (20 % del capital cada mes) y se abona al capital cuando se puede; si solo se paga el rédito, la deuda nunca baja. También cobro diario o semanal. En la práctica, interés sobre el capital original. [El Día, jun 2026]
- Minicréditos fintech: RD$5,000–50,000, 24 %–96 % anual (hasta ~200 % en financiamiento de celulares), con descuentos al desembolso. No supervisados por la SB. [Diario Libre, feb 2024]
- Tasa flat formal: no se confirmó en bancos ni cooperativas; uso confirmado en prestamistas.

## 7. Qué debería soportar Finan (recomendaciones de la investigación)

### Cuentas de ahorro
- Tipo de institución: banco, asociación, cooperativa, casa/alcancía, san, otra.
- Tasa nominal anual (permitir 0 %) y, opcional, la TAE publicada.
- Tasa escalonada por saldo (opcional): lista de tramos.
- Base de cálculo: balance diario o promedio mensual; base 360 por defecto.
- Interés compuesto o simple; capitalización mensual, trimestral, anual, al vencimiento o ninguna.
- Retención de ISR: 10 % por defecto en bancos y asociaciones; configurable en cooperativas.
- Cargos recurrentes: balance mínimo y monto del cargo.
- Cooperativas: aportaciones (no retirables; excedentes anuales que anota el usuario), ahorro retirable (límite de retiros por mes opcional), ahorro programado (bloqueado hasta una fecha).
- Proyección a 3, 6 y 12 meses con interés compuesto y aportes periódicos opcionales, neta de retención. Sin fecha límite obligatoria.
- Registro manual del interés real para comparar con lo estimado.
- Historial de tasa con fecha de vigencia.

### Certificados
- Monto, tasa, plazo, apertura y vencimiento, renovación automática, pago del interés (a una cuenta o reinvertido), penalidad por cancelación anticipada (% del interés).

### Transferencias
- 0.20 % en transferencias a terceros, cheques y pagos de préstamos o tarjetas por transferencia; no entre cuentas propias ni retiros propios. Tasa configurable.

### San
- Cuota, frecuencia, participantes, mi turno, inicio. Cuándo cobro y cuánto, cuánto he pagado y cuánto falta. Ahorro antes del turno, deuda después.

### Préstamos
- Métodos: francés, solo rédito (informal), flat (opcional). Tasa mensual o anual.
- Tasa fija N meses y luego variable: cambiar la tasa desde una fecha y recalcular la cuota.
- Seguros en la cuota separados de capital e interés. Gastos de cierre (monto recibido ≠ prestado). Mora (% o fijo, días de gracia). Penalidad por pago anticipado.
- Préstamo de cooperativa con garantía en ahorros o aportaciones: enlazar la cuenta y mostrar el saldo comprometido.
- Tarjetas: corte, fecha límite, pago mínimo, tasa mensual, interés solo si no se paga el total, extrafinanciamientos aparte.

### Metas
- Con tasa, mostrar cuándo se llega con interés compuesto.
- Ahorro navideño como plantilla: aporte fijo, entrega en diciembre, interés simple.
- Aviso opcional de que las cooperativas no tienen garantía del Fondo de Contingencia.

## Lo que no se pudo confirmar
- Cada cuánto capitaliza cada cooperativa (por eso es un campo).
- Si las cooperativas aplican la retención del 10 % de ISR a todos sus socios.
- Tasas actuales de ahorro y certificados en cooperativas (Coopnama, Vega Real) en 2026.
- La comisión típica del organizador de un san.
- Que bancos o cooperativas usen tasa flat formalmente.
- No se revisaron tarifarios de Banreservas, Popular, BHD ni AIRAC; las cifras de banco son de APAP como ejemplo.

## Fuentes principales
- APAP, tarifario ago 2026: https://www.apap.com.do/wp-content/uploads/2021/09/Tarifario-Escala-de-Tasas-Activas-y-Pasivas-vigente-01-de-Agosto-2026.pdf
- APAP, préstamo de consumo digital 2026: https://apap.com.do/wp-content/uploads/2021/05/Prestamo-de-Consumo-Digital-2026.pdf
- JMMB, cálculo de intereses: https://do.jmmb.com/sites/default/files/JMMB%20Bank/Calculo%20Intereses.pdf
- DGII, retención de ISR en intereses (ene 2025): https://dgii.gov.do/legislacion/consultas/Consultas%20Tecnicas%202025/Enero/Consulta%2012-Retenci%C3%B3n%20de%20ISR%20pago%20de%20intereses.pdf
- SB, Reglamento de Protección al Usuario: https://www.sb.gob.do/media/0nkbgbai/reglamento-de-proteccion-al-usuario-de-los-productos-y-servicios-financieros.pdf
- SB, Reglamento de Tarjetas de Crédito: https://www.sb.gob.do/media/zgyl2t3i/reglamento-de-tarjetas-de-credito.pdf
- Coopsema, reglamentos 2025: https://coopsema-documentos.s3.us-east-1.amazonaws.com/reglamentos_coopsema_2025.pdf
- El Dinero, transferencias 0.20 %: https://eldinero.com.do/371045/reforma-fiscal-el-0-2-por-transferencia-bancaria-ya-esta-en-vigor-cuando-no-aplica/
- Diario Libre, impuesto a transferencias: https://diariolibre.com/economia/finanzas/2026/07/02/transferencias-bancarias-conoce-cuando-aplica-y-cuando-no-el-impuesto/3587175
- El Dinero, impuesto a intereses: https://eldinero.com.do/370742/impuesto-a-intereses-de-ahorros-resulta-muy-superior-al-10/
- Acento, depósitos asegurados y cooperativas: https://acento.com.do/economia/su-banco-tiene-sus-depositos-asegurados-su-cooperativa-no-9773233.html
- El Dinero, Navicoop: https://eldinero.com.do/345502/coopnama-depositara-mas-de-rd1900-millones-de-su-programa-de-ahorro-navideno-a-los-maestros/
- El Día, sanes: https://eldia.com.do/los-sanes-el-ahorro-de-confianza-que-sigue-moviendo-la-economia-de-miles-de-dominicanos/
- Revista Mercado, ENIEF 2024: https://revistamercado.do/empresas/33-8-de-los-dominicanos-guarda-dinero-en-casa/
- Revista Mercado, tarjetas 2026: https://revistamercado.do/market-brief/finanzas/las-tarjetas-de-credito-en-rd-cobran-hasta-58-de-interes-cuanto-pagas-de-mas-al-financiar-compras/
- El Día, préstamos informales: https://eldia.com.do/dinero-rapido-deudas-permanentes-la-realidad-detras-de-los-prestamos-informales/
