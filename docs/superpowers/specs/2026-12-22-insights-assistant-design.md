# Asistente: «El asistente notó» (Fase 5, tarea 7)

Fecha: 2026-12-22. Eduardo pidió seguir con el asistente y dejó las decisiones a Claude («Decide tú y empieza»). Todo lo que sigue son decisiones de Claude.

## Qué es

Una tarjeta en Inicio con hasta tres observaciones sobre los gastos, calculadas en el equipo. Sin IA, sin red, sin paquetes nuevos. Desaparece cuando no hay nada que decir.

## Por qué así

- La prueba de IA local del mismo día (modelos de 270 M a 1,5 B parámetros) leyó peor que los lectores deterministas; para cálculos sobre los propios datos la IA no aporta, solo podría redactar. Se deja fuera.
- Lo que Finan ya muestra no se repite: resumen del mes, reportes por categoría, costo anual de suscripciones registradas y cambio de precio de una regla.

## Observaciones (orden de importancia)

Todas usan `base_amount_minor` de gastos vivos (sin transferencias ni ajustes), subcategorías sumadas a su categoría madre, `int` y `BigInt` con redondeo half-even.

1. **Gasto grande**: un gasto de los últimos 7 días que vale 3 veces o más la mediana de su categoría en los 90 días anteriores (al menos 5 gastos para comparar) y al menos el 10 % del gasto mensual promedio de los 3 meses completos anteriores.
2. **Categoría que subió**: desde el día 5 del mes, una categoría que este mes, hasta hoy, gastó al menos 25 % más que su promedio de los 3 meses anteriores hasta el mismo día (con datos en al menos 2 de esos meses), y la diferencia vale al menos el 5 % del gasto promedio total a esa fecha. Si hay varias, la de mayor diferencia.
3. **Posible suscripción**: misma contraparte (o, sin contraparte, la misma descripción sin distinguir mayúsculas ni espacios) cobrada una sola vez en cada uno de los 3 meses completos anteriores, con montos a ±10 % de la mediana, y ningún cobro registrado por una regla recurrente. Si hay varias, la de mayor monto.
4. **Gastos pequeños frecuentes**: este mes, una categoría con 10 gastos o más que juntos suman al menos el 10 % del gasto del mes y en promedio no pasan del 5 %.

Máximo una de cada tipo y tres en total.

## Fuera de alcance

Descartar una observación, tocarla para ir a los movimientos, notificaciones del sistema, ingresos y redacción con IA.

## Código

`lib/features/insights/`: `domain/insights_engine.dart` (puro), `data/drift_insights_repository.dart` (SQL estático con parámetros), `providers.dart`, `presentation/insights_card.dart`. Textos en `app_es.arb` (`insight*`). Montos con `AmountText` (respeta el modo privacidad).
