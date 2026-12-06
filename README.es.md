# Mac Power Meter

[English](README.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · **Español** · [Français](README.fr.md) · [Deutsch](README.de.md) · [MIT](LICENSE)

Consulta la potencia actual (W) en la barra de menús de tu Mac Intel. La app acumula por separado el consumo (kWh) con alimentación externa y con batería. La interfaz está disponible en inglés y chino simplificado.

<img src="panel-en.png" width="350" alt="Mac Power Meter">

## Compilar y abrir

Necesitas macOS 15 o posterior, un Mac Intel con un sensor AppleSMC `PSTR` accesible y las herramientas de línea de comandos de Xcode con Swift y el SDK de macOS 15 o posterior. Se ha probado en un MacBook Pro Intel. No se ha probado en equipos con chip de Apple.

Descarga el repositorio y ejecuta estos comandos en la carpeta que contiene `build.sh`.

```sh
zsh build.sh
open build/MacPowerMeter.app
```

El script compila la app, la firma localmente con una firma ad hoc y ejecuta las pruebas de medición. Para el uso diario, cierra la app, muévela a Aplicaciones y ábrela desde allí. Puedes añadirla a **Ajustes del Sistema → General → Ítems de inicio y extensiones**. Ejecuta solo una copia a la vez.

## Uso

- Haz clic en la potencia para abrir o cerrar el panel. Haz clic con el botón derecho para elegir el idioma o salir.
- El panel muestra energía y tiempo medido por fuente, además del consumo total. Solo lee la velocidad de los ventiladores mientras está abierto.
- Con **New note** puedes medir una tarea y darle un nombre. El registro continúa al cambiar de fuente. Pulsa **End** para guardarlo. **Reset totals** conserva todos los registros, incluso el que esté en curso.

## Medición y datos

La app toma una lectura por segundo aproximadamente. Multiplica la media de dos lecturas consecutivas por el tiempo transcurrido. Una media de 50 W durante dos horas equivale a 0,10000 kWh. Es una estimación del consumo del sistema. No mide por separado la energía tomada del enchufe ni la carga de la batería.

Se excluyen el reposo, las pausas largas, las lecturas ausentes y el intervalo de cambio de fuente. Un guion indica que no hay lectura. Los datos se guardan en `~/Library/Application Support/MacPowerMeter/energy-v1.json` y no se envían por la red. Al reiniciar se retoma el total guardado. Un cierre forzado puede perder unos 15 segundos de datos.

## Pruebas en el equipo

Estas pruebas usan datos temporales. Deja el panel abierto hasta que cada prueba termine.

```sh
build/MacPowerMeter.app/Contents/MacOS/MacPowerMeter --ui-check --english
build/MacPowerMeter.app/Contents/MacOS/MacPowerMeter --ui-check --chinese
```
