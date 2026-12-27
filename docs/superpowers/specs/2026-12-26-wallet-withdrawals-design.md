# Retiros a la cartera

Pedido por el usuario el 2026-12-26. Cuando un aviso del banco dice que se retiró dinero, ese dinero sale de la cuenta de banco y entra a la cartera. Es una transferencia: ni gasto ni ingreso.

## Qué había

Un retiro leído ya proponía una transferencia, pero solo completaba el destino si existía una única cuenta de efectivo al leer la alerta. Sin ninguna, o con varias, quedaba «Falta cuenta destino» y había que editar.

## Qué cambia

1. **Sin cartera**: el retiro muestra «Crear Cartera/monedero». Al tocarlo se crea una cuenta de tipo Efectivo con ese nombre, en la moneda del retiro y con saldo inicial 0. Un diálogo recuerda después poner el saldo inicial en Cuentas si ya había efectivo; también evita que un segundo toque caiga en «Aprobar».
2. **Varias cuentas de efectivo**: el retiro muestra «Elegir cartera». La elegida queda como principal de su moneda y recibe los siguientes retiros. También se marca en el formulario de la cuenta, con «Cartera principal».
3. **Origen**: si la alerta no trae los últimos 4 dígitos y hay una sola «Cuenta bancaria» en esa moneda, se propone esa. No se adivina si los trae y no coinciden con ninguna cuenta, si nombra dos terminaciones distintas o si la institución de la cuenta es otro banco.
4. La tarjeta de la bandeja dice a qué cuenta entra el dinero.

## Reglas

- Solo sirven de destino las cuentas de efectivo activas, en la moneda del retiro y distintas del origen.
- El destino se calcula cada vez que se muestra o aprueba el retiro, no solo al leerlo. Así, crear o elegir la cartera completa todos los retiros que esperaban.
- Crear o elegir la cartera nunca aprueba el retiro.
- Una cartera principal archivada, borrada o de otra moneda cuenta como ninguna.

## Dónde se guarda

El usuario pidió que se sincronice. La principal es la cuenta de efectivo con `sort_order = 1`. Ese campo ya existe, ya se sincroniza y ya va en el respaldo, y la app no lo usaba para nada en las cuentas (todas valen 0).

- No cambia el esquema local ni Supabase.
- La lista de cuentas ya no se ordena por ese campo, solo por nombre: los formularios empiezan en la primera cuenta, y elegir una cartera no debe cambiar cuál es.
- Una versión anterior conserva el valor al editar la cuenta y la muestra al final. Por eso es 1 y no un número negativo.
- Si dos dispositivos sin conexión eligen carteras distintas, al sincronizar quedan dos. Cuenta como ninguna, y la bandeja vuelve a preguntar; elegir una quita la otra.
- La sincronización guarda la fila completa más reciente. Si otro dispositivo sin conexión edita la cartera con los datos viejos, la elección puede perderse: la bandeja vuelve a preguntar.
- Si algún día se ordenan las cuentas a mano, hará falta otro campo.

## Alternativas descartadas

- `app_meta`: fue la primera versión. Es local, así que habría que elegirla en cada dispositivo.
- Columna nueva en `accounts` o `user_settings`: pide una migración local y otra en Supabase para un solo dato.

## Fuera de alcance

Marcar la principal desde la lista de cuentas, y los avisos que solo informan el balance «disponible para retiros»: ahí no se movió dinero.
