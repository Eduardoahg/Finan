# Retiros a la cartera

Pedido por el usuario el 2026-12-26. Cuando un aviso del banco dice que se retiró dinero, ese dinero sale de la cuenta de banco y entra a la cartera. Es una transferencia: ni gasto ni ingreso.

## Qué había

Un retiro leído ya proponía una transferencia, pero solo completaba el destino si existía una única cuenta de efectivo al leer la alerta. Sin ninguna, o con varias, quedaba «Falta cuenta destino» y había que editar.

## Qué cambia

1. **Sin cartera**: el retiro muestra «Crear Cartera/monedero». Al tocarlo se crea una cuenta de tipo Efectivo con ese nombre, en la moneda del retiro y con saldo inicial 0. El aviso que sale después recuerda editarla en Cuentas si ya había efectivo.
2. **Varias cuentas de efectivo**: el retiro muestra «Elegir cartera». La elegida queda como principal de su moneda y recibe los siguientes retiros. También se marca en el formulario de la cuenta, con «Cartera principal».
3. **Origen**: si la alerta no trae los últimos 4 dígitos y hay una sola «Cuenta bancaria» en esa moneda, se propone esa. Si los trae y no coinciden con ninguna cuenta, no se adivina.
4. La tarjeta de la bandeja dice a qué cuenta entra el dinero.

## Reglas

- Solo sirven de destino las cuentas de efectivo activas, en la moneda del retiro y distintas del origen.
- El destino se calcula cada vez que se muestra o aprueba el retiro, no solo al leerlo. Así, crear o elegir la cartera completa todos los retiros que esperaban.
- Crear o elegir la cartera nunca aprueba el retiro.
- Una cartera principal archivada, borrada o de otra moneda cuenta como ninguna.

## Dónde se guarda

En `app_meta` (`wallet.main.<moneda>`), que es local. No cambia el esquema ni Supabase. La bandeja también es local, así que cada dispositivo elige la suya.

## Alternativas descartadas

- Columna nueva en `accounts` o `user_settings`: se sincronizaría, pero pide una migración local y otra en Supabase para una preferencia que solo usa la bandeja.
- Reusar `sort_order`: ya se sincroniza, pero mezcla el orden de la lista con esta elección.

## Fuera de alcance

Marcar la principal desde la lista de cuentas, y los avisos que solo informan el balance «disponible para retiros»: ahí no se movió dinero.
